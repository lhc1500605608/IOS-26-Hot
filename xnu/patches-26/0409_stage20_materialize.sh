#!/bin/sh
set -eu
D="$(cd "$(dirname "$0")" && pwd)"
python3 - "$D" <<'PY'
import base64, gzip, hashlib, os, sys
d = sys.argv[1]
data = """\
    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
    UPDzX7v0udSGOQAA
"""
raw = gzip.decompress(base64.b64decode(data))
assert hashlib.sha256(raw).hexdigest() == "6e0396b47f58de1d0c25b5d5a59c0d51c7f06269f81a8735380debad63f9dde0", "sha mismatch"
name = "0409-sweet-gpu-a640-gmem-mrt2-rt-triangle-stage20.patch"
cands = [os.path.join(d, "xnu", "patches-26", name), os.path.join(d, "patches-26", name), os.path.join(d, name)]
out = next((p for p in cands if os.path.isdir(os.path.dirname(p))), cands[-1])
open(out, "wb").write(raw)
print("wrote", out, len(raw), hashlib.sha256(raw).hexdigest())
PY
