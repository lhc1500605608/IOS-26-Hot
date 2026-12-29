#!/bin/sh
set -eu
D="$(cd "$(dirname "$0")" && pwd)"
python3 - "$D" <<'PY'
import sys, os, base64, gzip, hashlib
d = sys.argv[1]
p = os.path.join(d, '0396_stage7_materialize.sh')
s = open(p).read()
bad = 'FGA2+THMJnz/J3z/J3z/J3z/J3z/J3z/J3z/J3z/JzLM'
good = 'FGA2+THMJnz/J3z/J3z/J3z/J3z/J3z/J3z/JzLM'
if bad in s:
    s = s.replace(bad, good, 1)
    print('fixed 0396 materializer duplicate J3z/')
a = s.index("<<'EOF'\n") + len("<<'EOF'\n")
b = s.index("\nEOF", a)
b64 = ''.join(s[a:b].split())
raw = gzip.decompress(base64.b64decode(b64))
sha = hashlib.sha256(raw).hexdigest()
assert sha == '367464c4753c0bdd32573323d5d84f50d7d93bebed131c3de56ed38f2db04cf9', sha
out = os.path.join(d, '0396-sweet-gpu-a640-selected-shadow-array-dynlod-grad.patch')
open(out, 'wb').write(raw)
# Replace the materializer with a POSIX/macOS-safe no-op: payload already expanded above.
open(p, 'w').write('#!/bin/sh\nset -eu\nD="$(cd "$(dirname "$0")" && pwd)"\ntest -s "$D/0396-sweet-gpu-a640-selected-shadow-array-dynlod-grad.patch"\n')
print('wrote', out, len(raw), sha)
PY
