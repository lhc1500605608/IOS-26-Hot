#!/bin/bash
# Fix a single base64 character typo in 0395_stage6_materialize.sh before it runs.
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
F="$D/0395_stage6_materialize.sh"
python3 - "$F" <<'PY'
import sys
f = sys.argv[1]
s = open(f).read()
bad = "7Xdz683aUDyoLg4/WD8e"
good = "7XdD683aUDyoLg4/WD8e"
if bad in s:
    assert s.count(bad) == 1
    open(f, "w").write(s.replace(bad, good))
elif good not in s:
    raise SystemExit("unexpected materializer payload")
PY
