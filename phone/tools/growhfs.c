#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/attr.h>
#include <sys/ioctl.h>

extern int fsctl(const char *path, unsigned long request, void *data, unsigned int options);

#define HFSIOC_RESIZE_VOLUME _IOW('h', 2, uint64_t)

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: growhfs <mount_path> <size_gib>\n");
        return 2;
    }
    const char *path = argv[1];
    uint64_t gib = strtoull(argv[2], NULL, 0);
    uint64_t new_size = gib * 1024ULL * 1024ULL * 1024ULL;
    printf("Extending %s to %llu GiB (%llu bytes) via HFSIOC_RESIZE_VOLUME (0x%lx)...\n",
           path, (unsigned long long)gib, (unsigned long long)new_size, (unsigned long)HFSIOC_RESIZE_VOLUME);
    int rc = fsctl(path, HFSIOC_RESIZE_VOLUME, &new_size, 0);
    if (rc != 0) {
        fprintf(stderr, "fsctl failed: rc=%d errno=%d (%s)\n", rc, errno, strerror(errno));
        return 1;
    }
    printf("SUCCESS! Volume %s extended to %llu GiB.\n", path, (unsigned long long)gib);
    return 0;
}
