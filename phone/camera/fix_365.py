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
import base64 as _b64, gzip as _gzip, os as _os, subprocess as _sp, tempfile as _tf
_hal = 'src/raphael_camera_hal.c'
_s = open(_hal).read()
if 'fix_366: AF peak prominence' not in _s:
    _raw = _gzip.decompress(_b64.b64decode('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'))
    _fd, _p = _tf.mkstemp(suffix='.patch', prefix='fix366-')
    _os.close(_fd)
    try:
        open(_p, 'wb').write(_raw)
        _sp.run(['git', 'apply', '--whitespace=nowarn', _p], check=True)
    finally:
        _os.unlink(_p)
    print('fix_366: AF prominence/restore/retry applied to ' + _hal)
else:
    print('fix_366: already applied')