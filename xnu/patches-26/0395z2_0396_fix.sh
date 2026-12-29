#!/bin/sh
set -eu
D="$(cd "$(dirname "$0")" && pwd)"
python3 - "$D" <<'PY'
import sys, os
d = sys.argv[1]
p = os.path.join(d, '0396_stage7_materialize.sh')
s = open(p).read()
bad = 'FGA2+THMJnz/J3z/J3z/J3z/J3z/J3z/J3z/J3z/JzLM'
good = 'FGA2+THMJnz/J3z/J3z/J3z/J3z/J3z/J3z/JzLM'
if bad in s:
    s = s.replace(bad, good, 1)
    print('fixed 0396 materializer duplicate J3z/')
if 'D="$(cd "$(dirname "$0")" && pwd)"' not in s:
    s = s.replace('set -eu\n', 'set -eu\nD="$(cd "$(dirname "$0")" && pwd)"\n', 1)
s = s.replace('> xnu/patches-26/0396-sweet-gpu-a640-selected-shadow-array-dynlod-grad.patch', '> "$D/0396-sweet-gpu-a640-selected-shadow-array-dynlod-grad.patch"')
s = s.replace('echo "367464c4753c0bdd32573323d5d84f50d7d93bebed131c3de56ed38f2db04cf9  xnu/patches-26/0396-sweet-gpu-a640-selected-shadow-array-dynlod-grad.patch" | sha256sum -c -', 'echo "367464c4753c0bdd32573323d5d84f50d7d93bebed131c3de56ed38f2db04cf9  $D/0396-sweet-gpu-a640-selected-shadow-array-dynlod-grad.patch" | sha256sum -c -')
open(p, 'w').write(s)
print('ensured 0396 materializer writes beside script')
PY
