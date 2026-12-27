#!/usr/bin/env python3
# fix_365: a stream reservation (RequestStreams, graph false) must not take the sensor away from
# the stream that is already running on it.
# At every camera open the capture graph asks for the back stream (which starts sensor 1), then
# asks for the front stream (stream_begin stopped the back stream: 580-715 ms, sensor 2 ran ~27
# frames with graph=0), gives both back, builds the device again and only then starts the back
# stream for real. That hand-over is the "the back camera's frames stop for the front camera's"
# flash / tearing at the start of every preview. Only the graph's own start (graph true) should
# stop the other stream and switch sensors; a reservation pre-warms only when the sensor is idle.
p = 'src/camera_device.c'
s = open(p).read()
if 'fix_365: a reservation keeps' not in s:
    old = """\tif (s->running) {
\t\treturn 0;
\t}
\t/* one camera at a time: the kernel gives one sensor's frames (the other stream's worker stopped first) */
\tfor (int i = 0; i < 2; i++) {
\t\tif (all_streams[i] != NULL && all_streams[i] != o && stream_of(all_streams[i])->running) {
\t\t\tsay("stream: the %s's frames stop for the %s's", stream_of(all_streams[i])->camera->name, s->camera->name);
\t\t\t(void)stream_stop(all_streams[i]);
\t\t}
\t}
\ts->running = true;
"""
    new = """\tif (s->running) {
\t\treturn 0;
\t}
\t/* fix_365: a reservation keeps the camera that is already on the sensor. RequestStreams is
\t * not a start: the graph reserves the back stream, probes the front stream's formats, gives
\t * both back, and only starts the stream it really uses afterwards. Bringing the front stream
\t * up on that probe stopped the back stream and switched sensors at every open. So graph
\t * false pre-warms only when no other stream is running; graph true (the graph's own start)
\t * does the hand-over below. */
\tif (!graph) {
\t\tfor (int i = 0; i < 2; i++) {
\t\t\tif (all_streams[i] != NULL && all_streams[i] != o && stream_of(all_streams[i])->running) {
\t\t\t\tsay("stream: reservation keeps the %s for the %s's (fix_365)",
\t\t\t\t    stream_of(all_streams[i])->camera->name, s->camera->name);
\t\t\t\treturn 0;
\t\t\t}
\t\t}
\t}
\t/* one camera at a time: the kernel gives one sensor's frames (the other stream's worker stopped first) */
\tfor (int i = 0; i < 2; i++) {
\t\tif (all_streams[i] != NULL && all_streams[i] != o && stream_of(all_streams[i])->running) {
\t\t\tsay("stream: the %s's frames stop for the %s's", stream_of(all_streams[i])->camera->name, s->camera->name);
\t\t\t(void)stream_stop(all_streams[i]);
\t\t}
\t}
\ts->running = true;
"""
    assert s.count(old) == 1, 'fix_365 anchor not unique: %d' % s.count(old)
    s = s.replace(old, new, 1)
    open(p, 'w').write(s)
    print('fix_365: reservation no-preempt applied')
else:
    print('fix_365: already applied')

# 0366: AF peak prominence + restore saved focus + AF_HOLD retry backoff (391 production trace:
# flat noise curve trusted at 576, low-confidence hold at 579 for 90 s). The diff is kept as a
# gzip+base64 blob (same pattern as the stage scripts) and applied to src/raphael_camera_hal.c.
# build.sh calls fix_365.py before its AF grep assertions, so the patched source is compiled.
# git apply must run from the repo root with root-relative paths; from phone/camera a
# src/... patch is silently ignored as outside the current directory.
import base64 as _b64, gzip as _gzip, os as _os, subprocess as _sp, tempfile as _tf
_hal = 'src/raphael_camera_hal.c'
_s = open(_hal).read()
if 'fix_366: AF peak prominence' not in _s:
    _raw = _gzip.decompress(_b64.b64decode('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'))
    _fd, _p = _tf.mkstemp(suffix='.patch', prefix='fix366-')
    _os.close(_fd)
    try:
        open(_p, 'wb').write(_raw)
        _root = _os.path.abspath(_os.path.join('..', '..'))
        _sp.run(['git', '-C', _root, 'apply', '--whitespace=nowarn', _p], check=True)
    finally:
        _os.unlink(_p)
    print('fix_366: AF prominence/restore/retry applied to ' + _hal)
else:
    print('fix_366: already applied')
