#!/bin/sh
set -eu
python3 - <<'PY'
p = 'xnu/patches-26/0396_stage7_materialize.sh'
s = open(p).read()
bad = 'FGA2+THMJnz/J3z/J3z/J3z/J3z/J3z/J3z/J3z/JzLM'
good = 'FGA2+THMJnz/J3z/J3z/J3z/J3z/J3z/J3z/JzLM'
if bad in s:
    s = s.replace(bad, good, 1)
    open(p, 'w').write(s)
    print('fixed 0396 materializer duplicate J3z/')
else:
    print('0396 materializer already fixed')
PY
