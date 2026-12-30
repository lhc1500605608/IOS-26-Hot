#!/bin/sh
set -eu
D="$(cd "$(dirname "$0")" && pwd)"
python3 - "$D" <<'PY'
import base64, gzip, hashlib, os, sys
d = sys.argv[1]
data = """H4sIAAAAAAACA+VYbW/iRhD+DL9iGiknO5iydhxCwnENeUGHmlxOgbt8SE8rYy/UKmBkm4S7XvrbO7vrlzUQwqVXtWotJfbO7s7Mzj4z84hqtQpObRB5NY/d16IHxmI6ms1/dMuVSgUGa2dOTqBaPzJNow4V8TYP4OSkDPwhC5I8c+Pv+C7DY7MM5UptD0ZsykInZh4Mw2ACTt0mdDaxoRc7I2ZaMJj7Y4+67pzGwWg0ZtQfaKbpWsREReOxDnu1ciWKndh3wQ2mUQxzfxrvWzSWugo77z5BC34vV+QZD4ldR3fsuZEd2PTEIDNgFEKxPFinwF1SkBp7Voupajl6cqaRzBxZjVyBVZeD1JhNGowcJhsPXVs1lq79ywHYFEb3BWHcGIBiGDdHYTkAZtFYHiwEYaUMCXjuA98rS8xEk+A3RsP5VONCvYyQ4dlikkbjiKcLfhw1jIYp8qVUKoUuwsofmOaQhm6Tix45ukslxHcVHyA2MY8lpAEx7UaHNrTREpydfYDoczRhk+qbkfgvRyAhCxUILQ/cMXNCqYmjvVTyh6Bxoy0gOscz+pChngN+4HjoETHEYOiHmBU4XHSSZ95c3RJHd5bIDr6N8PzkS3CFmHXHIRWnrJpr9noPhOuXM+h9xGLNi2Ie7vaBAZH/hQVDLtH1wpovLAwMbi9ZwcfpEqdOH0I/Zhp+zIJgTGeO9gorlyECR3tX1z9f0N7ZDb3udHQDpKqX6umeJmpWS0amdHUqNZEGCSdkkNBUNB9M/JgXK2kstX7vaGvsCjUc4FoaV1172izUwEZfLURx6gHiQfVAwQUPQMgcb5s4ItxEtuhGAons8HKYHnirO97mkre7nfNeP7keYXCNqe8FlpegRRYLkaJFrCgTmf5CLr0MJptwoppcRclWUHg+2MMgzO2DLzIfX6/VtVxQaaEDKQoFRHHmzv8EP7REIYevX0FIEHbmWqmVSIdDVbqfSXPtWQaIyifgr5Y+v5muS9ZUKqnkUb4f8/uR1UzTltjEnp5IeE/AET/mHfkk9cjtAwyqsDtzogh1LKUkvHpVKKaKKHU7q1njYKTt8GsRt3IsW0botnaTbkDlN+5r7c5rJrFsEIdtkcXuAuKIv0ljYcgX4JkSCexGoKXkKutBYTCfenHozwrdSCEPkHWmvJ8eQ+fyQ+8tPbu+vL6h/V5NDs8v3vff4tCA7ruP7cvuebt/IdfUxJQBt+1un15dXNHbm27/AhfedroG3JxSdIWevetfNmEWRHE1aYJ5CwyZp/8y3cnrZR5hQwmtkcZUaYBpScMryz7N5BOjU1Qp7u8n2Hnf7vV24Bh2Ou3u5U6SACJ3lavlYMTFiuRY8UXsQXhspgMH4haS8w6D8Th4QEY8+Az754DX4ky5fHsCYNFRyNg04wAWDeJfWaiMRUxyaU4NknmXTWM51VyjHV0q0oH/ZEO3/vmObq1t6f/X9tu/6dKPPfVmORDvIzrwp8VrzeXforuzonv4hO7hN+leh0muZRmMUqaSBSXVvj9bSMz9y4hCtuF+my7MlSAn8PW8F8vkuRcpg3WNEP4315W6mHd/No7YConIqmXKI5bLZYFOJKs3MAqlmm57Hm3fgj2o25zuWDp+2vpTZMNS2Ia1hm7kEFJlqUeFGGWzsnu8wXshZEn4ugUmSjcRlYOEqEi7/Ets5UTFJkd1EPHCEUgnUmKi8JdnOIobTGZjxn8zGjAEGQO28KPYn44K7bJ72oQHh5dyeVbpP+eNhPA/cKYe/NGoHyQzs8UKt7BUcpEG0lDCoXbXQudcbbNLireiGNYqx7AKJCP1KWcZZeA/PvDfH/4EuQ09pRUUAAA="""
raw = gzip.decompress(base64.b64decode(data))
assert hashlib.sha256(raw).hexdigest() == "742c30df3e90b42d532d1cf326ce3e955ccd9d0dc4203d86b7367c3ee48193e1", "sha mismatch"
name = "0401-sweet-gpu-a640-ccu-transition-smoke.patch"
cands = [os.path.join(d, "xnu", "patches-26", name), os.path.join(d, "patches-26", name), os.path.join(d, name)]
out = next((p for p in cands if os.path.isdir(os.path.dirname(p))), cands[-1])
open(out, "wb").write(raw)
print("wrote", out, len(raw), hashlib.sha256(raw).hexdigest())
PY
