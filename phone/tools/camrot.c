#include <CoreFoundation/CoreFoundation.h>
#include <CoreMedia/CoreMedia.h>
#include <CoreVideo/CoreVideo.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

/*
 * libcamrot.dylib:
 * Fix BWPreviewStitcherNode 90-degree unrotated band on 1080x2340 K20 Pro
 * (raphael) display where upstream libhakios.media.dylib fix_375 only matches
 * 1126x2500.
 *
 * Geometry measured on K20 Pro 1080x2340 (stride 1088):
 *   Active unrotated 4:3 band in stitcher output: y = [294..1737], band_h = 1444.
 *   Back camera  (rot=90,  flipV=0): bx = (yo+0.5)*W/H - 0.5, by decreases with xo.
 *   Front camera (rot=270, flipV=1): bx = (yo+0.5)*W/H - 0.5, by increases with xo.
 */

#define CANVAS_W 1080
#define CANVAS_H 2340
#define BAND_Y0  294
#define BAND_H   1444
#define MAX_STRIDE 1152

static IMP g_orig_emit = NULL;
static Class g_cls_stitcher = Nil;
static SEL g_sel_node = NULL;

static int g_luts_ready = 0;
static int g_bx_y[CANVAS_H];
static int g_by_y_back[CANVAS_W];
static int g_by_y_front[CANVAS_W];
static int g_bx_uv[CANVAS_H / 2];
static int g_by_uv_back[CANVAS_W / 2];
static int g_by_uv_front[CANVAS_W / 2];

static uint8_t *g_src_y = NULL;
static uint8_t *g_src_uv = NULL;
static size_t g_src_y_cap = 0;
static size_t g_src_uv_cap = 0;
static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;

static int g_logged_back = 0;
static int g_logged_front = 0;

static void camrot_log(const char *msg) {
    FILE *f = fopen("/private/var/tmp/camrot.log", "a");
    if (f) {
        fprintf(f, "%s\n", msg);
        fclose(f);
    }
}

static inline int clamp_i(int v, int lo, int hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

static void init_luts(void) {
    if (g_luts_ready) return;
    double step_x = (double)CANVAS_W / (double)CANVAS_H;
    double step_y = (4.0 / 3.0) * (double)BAND_H / (double)CANVAS_H;
    double cy = (double)BAND_H * 0.5;

    for (int yo = 0; yo < CANVAS_H; yo++) {
        int sx = (int)((yo + 0.5) * step_x);
        g_bx_y[yo] = clamp_i(sx, 0, CANVAS_W - 1);
    }
    for (int xo = 0; xo < CANVAS_W; xo++) {
        double off = ((double)CANVAS_W * 0.5 - (xo + 0.5)) * step_y;
        g_by_y_back[xo]  = clamp_i((int)(cy + off), 0, BAND_H - 1);
        g_by_y_front[xo] = clamp_i((int)(cy - off), 0, BAND_H - 1);
    }

    int uw = CANVAS_W / 2;
    int uh = CANVAS_H / 2;
    int ubh = BAND_H / 2;
    double ucy = (double)ubh * 0.5;
    for (int yo = 0; yo < uh; yo++) {
        int sx = (int)((yo + 0.5) * step_x);
        g_bx_uv[yo] = clamp_i(sx, 0, uw - 1);
    }
    for (int xo = 0; xo < uw; xo++) {
        double off = ((double)uw * 0.5 - (xo + 0.5)) * step_y;
        g_by_uv_back[xo]  = clamp_i((int)(ucy + off), 0, ubh - 1);
        g_by_uv_front[xo] = clamp_i((int)(ucy - off), 0, ubh - 1);
    }
    g_luts_ready = 1;
}

static int detect_is_front(CMSampleBufferRef sbuf) {
    if (!sbuf) return 0;
    CFTypeRef md = CMGetAttachment(sbuf, CFSTR("MetadataDictionary"), NULL);
    if (md && CFGetTypeID(md) == CFDictionaryGetTypeID()) {
        CFTypeRef pt = CFDictionaryGetValue((CFDictionaryRef)md, CFSTR("PortType"));
        if (pt && CFGetTypeID(pt) == CFStringGetTypeID()) {
            if (CFStringFind((CFStringRef)pt, CFSTR("Front"), 0).location != kCFNotFound) {
                return 1;
            }
            if (CFStringFind((CFStringRef)pt, CFSTR("Back"), 0).location != kCFNotFound) {
                return 0;
            }
        }
    }
    return 0;
}

static void rotate_1080x2340(CVPixelBufferRef pb, int is_front) {
    if (CVPixelBufferLockBaseAddress(pb, 0) != kCVReturnSuccess) return;

    uint8_t *base_y = (uint8_t *)CVPixelBufferGetBaseAddressOfPlane(pb, 0);
    size_t rb_y = CVPixelBufferGetBytesPerRowOfPlane(pb, 0);
    uint8_t *base_uv = (uint8_t *)CVPixelBufferGetBaseAddressOfPlane(pb, 1);
    size_t rb_uv = CVPixelBufferGetBytesPerRowOfPlane(pb, 1);

    if (!base_y || !base_uv || rb_y < CANVAS_W || rb_uv < CANVAS_W) {
        CVPixelBufferUnlockBaseAddress(pb, 0);
        return;
    }

    pthread_mutex_lock(&g_lock);
    init_luts();

    size_t need_y = (size_t)BAND_H * rb_y;
    size_t need_uv = (size_t)(BAND_H / 2) * rb_uv;
    if (need_y > g_src_y_cap) {
        uint8_t *p = (uint8_t *)realloc(g_src_y, need_y);
        if (p) { g_src_y = p; g_src_y_cap = need_y; }
    }
    if (need_uv > g_src_uv_cap) {
        uint8_t *p = (uint8_t *)realloc(g_src_uv, need_uv);
        if (p) { g_src_uv = p; g_src_uv_cap = need_uv; }
    }
    if (!g_src_y || !g_src_uv) {
        pthread_mutex_unlock(&g_lock);
        CVPixelBufferUnlockBaseAddress(pb, 0);
        return;
    }

    /* Copy only the active source band */
    memcpy(g_src_y, base_y + (size_t)BAND_Y0 * rb_y, need_y);
    memcpy(g_src_uv, base_uv + (size_t)(BAND_Y0 / 2) * rb_uv, need_uv);

    const int *by_y = is_front ? g_by_y_front : g_by_y_back;
    const int *by_uv = is_front ? g_by_uv_front : g_by_uv_back;

    /* Pre-multiply row offsets for this stride */
    size_t y_row_off[CANVAS_W];
    for (int xo = 0; xo < CANVAS_W; xo++) {
        y_row_off[xo] = (size_t)by_y[xo] * rb_y;
    }
    size_t uv_row_off[CANVAS_W / 2];
    for (int xo = 0; xo < CANVAS_W / 2; xo++) {
        uv_row_off[xo] = (size_t)by_uv[xo] * rb_uv;
    }

    /* Rotate Y plane */
    for (int yo = 0; yo < CANVAS_H; yo++) {
        int sx = g_bx_y[yo];
        uint8_t *dst = base_y + (size_t)yo * rb_y;
        const uint8_t *col = g_src_y + sx;
        for (int xo = 0; xo < CANVAS_W; xo++) {
            dst[xo] = col[y_row_off[xo]];
        }
    }

    /* Rotate interleaved UV plane (2 bytes per chroma sample) */
    int uh = CANVAS_H / 2;
    int uw = CANVAS_W / 2;
    for (int yo = 0; yo < uh; yo++) {
        size_t sx2 = (size_t)g_bx_uv[yo] * 2;
        uint16_t *dst = (uint16_t *)(base_uv + (size_t)yo * rb_uv);
        const uint8_t *col = g_src_uv + sx2;
        for (int xo = 0; xo < uw; xo++) {
            dst[xo] = *(const uint16_t *)(col + uv_row_off[xo]);
        }
    }

    pthread_mutex_unlock(&g_lock);
    CVPixelBufferUnlockBaseAddress(pb, 0);

    if (is_front && !g_logged_front) {
        g_logged_front = 1;
        camrot_log("camrot: first FRONT 1080x2340 frame rotated upright");
    } else if (!is_front && !g_logged_back) {
        g_logged_back = 1;
        camrot_log("camrot: first BACK 1080x2340 frame rotated upright");
    }
}

static void hook_emit_sample_buffer(id self, SEL _cmd, CMSampleBufferRef sbuf) {
    if (sbuf && g_cls_stitcher && g_sel_node) {
        id node = ((id (*)(id, SEL))objc_msgSend)(self, g_sel_node);
        if (node && object_getClass(node) == g_cls_stitcher) {
            CVPixelBufferRef pb = CMSampleBufferGetImageBuffer(sbuf);
            if (pb && CVPixelBufferGetPlaneCount(pb) >= 2) {
                size_t w = CVPixelBufferGetWidth(pb);
                size_t h = CVPixelBufferGetHeight(pb);
                if (w == CANVAS_W && h == CANVAS_H) {
                    int is_front = detect_is_front(sbuf);
                    rotate_1080x2340(pb, is_front);
                }
            }
        }
    }
    ((void (*)(id, SEL, CMSampleBufferRef))g_orig_emit)(self, _cmd, sbuf);
}

static void *install_thread(void *arg) {
    (void)arg;
    for (int i = 0; i < 200; i++) {
        Class cls_out = objc_getClass("BWNodeOutput");
        Class cls_st  = objc_getClass("BWPreviewStitcherNode");
        if (cls_out && cls_st) {
            SEL sel_emit = sel_registerName("emitSampleBuffer:");
            Method m = class_getInstanceMethod(cls_out, sel_emit);
            if (m) {
                g_cls_stitcher = cls_st;
                g_sel_node = sel_registerName("node");
                g_orig_emit = method_setImplementation(m, (IMP)hook_emit_sample_buffer);
                camrot_log("camrot: hooked -[BWNodeOutput emitSampleBuffer:] for 1080x2340");
                return NULL;
            }
        }
        usleep(50000);
    }
    camrot_log("camrot: timed out waiting for BWNodeOutput/BWPreviewStitcherNode");
    return NULL;
}

__attribute__((constructor))
static void camrot_init(void) {
    pthread_t th;
    if (pthread_create(&th, NULL, install_thread, NULL) == 0) {
        pthread_detach(th);
    }
}
