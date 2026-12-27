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