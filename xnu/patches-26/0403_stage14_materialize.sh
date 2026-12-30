#!/bin/sh
set -eu
D="$(cd "$(dirname "$0")" && pwd)"
python3 - "$D" <<'PY'
import base64, gzip, hashlib, os, sys
d = sys.argv[1]
data = """H4sIAAAAAAACA61Y61PbRhD/bP8VW2ZgZCzHp4dlGWKKQ3CGKcQZm7YfaEajJ9XUWK4kg5uW/717p9PLPhOTRDDotNrd3z7vVnQ6HbC7TuJ1Pf+xmzz5fmrdL1dv3Ga73QZH+Ob8HDrGoKfKBrTZXTPh/LwJDbLuE9UwCSEruQnPp01otpPUTkMX3GiRpLAKF6mmWinYhk6s+wf/wZpHtmclaRT7VujcfYYh/NtsM026gYqUlUzWhF0aW+vEcYhZ0AN60XWJjDzmwCR6VVYJMlmk9yidQRD+Lntlk8CsiuR0p2ZGAUHMDfNyuu0TrQ6hq+UroYjj160tvCgh1Co/8RV1hxemTxSRF2YJoSsVCFsMTU0NNiC0oAhIryqi65kqZ8M7s/ROEXlnOyrZ9IK/chRTFYk4jqIIrR3YppDukC2IHkcnZFAT0TK6adYhlDzdSBaZhPym2AuCrwYiq5Bu71Dl7OB3dwQKX3k7VPlieiCswIGqGTsgBpqwaCndEPaLYmpCL4gd7AoUGQgDhd0qDNRAVXZ4keVOAIGtpApF/L6Q7mj18rBVXoEDczNQgZtvIKQvTp8h7G7HrAVWIWrRqv0CQqmLaOgFY1MUV6WbkcByrMeXefjWqte8ULxCZLAtIhCv9shATNdyL6qbc4kugCZ7QVdl3TxQ+4vvYbliZvSByk+zTS/KNCHd1SsQ1WPIND2e1rpJWlBup8jT27mBeERcUb4m3ru8fhkchaceI8NltyD4Ui/gXFN7KYBb5lV2AL0aqK14+jvSZ78+9VUv9P3F81TukyMOIUrTN+eI1HNUeFFJk/KCF9+QIwYhTtOPytFWRW2Lf2+OqhX1AzeNquyuvvjOTWPLi+qmodQgSjacmttN4FPzYxR6zWxYTh6iv3wrXi0kSmw1cUymczgeeJpBB3FcGKas69kk3mjELo7S9w9W7J7S52c6izca3WPo4AVYBtoJzFL73gdFBzfp92GEMPDh5vIGkn8SHM07Z3RAh+vJ6D10zmB2O5leQhytFl4ah8tMz3GXag0DkCjeEEiLje+NRjHp388Ty7E9NIbI7CEIY/wSwMf1mF+r022RNLnT2ccAFeO/9IuCMiIf42EudpSMGEQxSIWKkAKc4u0tYHPruGq3c9NKoKWdGdIb8VzAfyBJIZydgdGCtyiLt4x0BIa2YjSTksh61ONmN6QS9rjFsoP3JHZbdyH1AEFeYvSSlDNSndkP1/zM/mIOEj+VvvhxxMKQhF/8KGDPrVbGaBvWUxymvoSLZRTNraUtHeG3msxyas1uJr9cWrOLqTUZj1syZKq+Wc/0gutBHws11N/XaHk/u+VaMACFFhqM12i5eseV7PieLBTveJ+DFdWEYMnKeQhTfMnhcvxHWxIgM3HAq8htS/oKJnRBR5PpWM3haf/kJlR6iMYg9m1vz7RmbVO4nD3mHu6l66tJeU2XlW32ZC9+RJ+VCh9RmyRt/EsBWyqj8MaidkMbjTsGfdVq3ZHPuR4a7kf4acgMK+0t0sC2K5aH6n6VKcp1NDhju51Tsm7lt+ftHc17IvuYzfaD3NYNBXObWbKv65X8QQdrrtTrYAUwnUs7Seg5URYfHB1BNQhFN86je+mAFgurlZPszIjd4aEHyDs8XHVpDQAL15CsD9eAHtMFMemS2p4/pQlfyZxwmIDEDiM8i144hjpn/BDyk2j+6IOhrw0dph/ejUzArZz1WhQEQ/Y/EnIC03fW9HI2uf7t0pp8upyObq8mH5ki5NAgiKMHjgHllAzzcOHbMaXgkQzLMHX/HLLjWob309HVR/h0YV1c/Fpovp21fx9fydn5iJwE0qimlp30XFgGFO2cZa9Ps85YLcK/Vz4s/bizDNf+HIMVxV7RLqPemzd0rY218ajX+mNxUG46Wd7kPGGVA1bOa06u1E6+R2AdFEvlc10dq4if4eDTaDY7gBM4GI+urg94/2dDBQNlhGc6q+B4gdPFc/N/PO28hUsUAAA="""
raw = gzip.decompress(base64.b64decode(data))
assert hashlib.sha256(raw).hexdigest() == "01cf1630a18e63302f810e2ec4c5ddcd71fe8efc2c8c8c0caaae95ac1c0c1908", "sha mismatch"
name = "0403-sweet-gpu-a640-gmem-load-store-smoke.patch"
cands = [os.path.join(d, "xnu", "patches-26", name), os.path.join(d, "patches-26", name), os.path.join(d, name)]
out = next((p for p in cands if os.path.isdir(os.path.dirname(p))), cands[-1])
open(out, "wb").write(raw)
print("wrote", out, len(raw), hashlib.sha256(raw).hexdigest())
PY
