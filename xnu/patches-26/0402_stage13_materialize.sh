#!/bin/sh
set -eu
D="$(cd "$(dirname "$0")" && pwd)"
python3 - "$D" <<'PY'
import base64, gzip, hashlib, os, sys
d = sys.argv[1]
data = """H4sIAAAAAAACA60Xa2/bNvCz/StuAVLYtTyTkqJIydzGTZ0iWNsUdrZ96ApBDyoV5kSBJDtph/z3HSnqZVOtV1QwYPJ47xeP4/EYvImfhZOQbSbZA2O5e3O//jXoj0Yj8JUnZ2cwthydaBaMxL9hw9lZH/hHHon4qL3WcHNMHN3GrdzoVrUxic3IMaFiQwuibbQ+PJ32oT/Kci+PAwiSuyyHdXyXG7qbg2eZxL25ZbdusGJe6mZ5kjI39j9+gin82x/1OCvT4sqstVIvQ6xN4vvEruAR//i6Fo04tmMTs0lLo4IW4UccLkRIzSVbj0R2k6SE+y01KhHE3lKvhHuMGG0Rpl4fKUl81ta2sqIWoTfxCaN6hxUYGaqywq5FmLQhwlOL5qpGWyKMqHLIUZPENAtW/pZ1dm0dVVnn+TrZtkIe+dTWVSS+T6lSW8ezlXCf7Ig4ktIJcVokRgG37bYIWoYbwSqVEN9WW0HwyFFphXCvg5XfgR90OAqPwg5WTA2PlBno6IbVIcIxlEnL4ZayXqhtKK0gXtTlKOIoHYXVqnSUo9MOK4rYKURgKelKEnashPtGOz08XWagY287KgrKBlI0xd3wWcrq9u2WYynRq1I9rkTQNomBVgg0SgOdNyOF5piP38aRrdVsWUHDisTZJVGQN2vEUcON0opmc66lK0STvUQ3aYPSUfuT76E5vwObV+COFXWYEB6YDRHNa8i2QxnWtkpGVLdTxDnqrO6wkVHUrjOKtUos0itWljoDQ9LZo8Ko8KdpGoaOBfQtB37Hmaxy1E6YvB8PcbGuaXesaJOXIfu5sah8uAtnhrrTYuzM7dihFfTbVpiVuMA29o2FOvQdcxQP08+KUdMKc39ydYzUneH/VvdWc9iHtstRezaH7s5At0VU4/EIx+NRH+R4vEnisF9Mxdlt8g9z0/XdgAOHfRyH+dBOiXOs86mdjyFmObb3er00wJE5CNY4Vic3Lu5+mQKBly3QidylMe5OOdkTn817vclzGOMHOAPqJ7DMvRsG1IAgO7ZghtrAm3fzdyBmdBi/ADGmQ8qyZLVhAvAlwyG+4PF8wjnGEQy4SqjEUEzyvV419d/cur4XorpE4+soTvFNgLvHC/mtT3cI8uyjKR4FnEj++NOC4yEaRxEeGNMChupkLB+EWc7fI7MjDbL4K0siDhkOWzhfWZoIhhKD70sUz3If0jhnA1zcJ8nKvfcGz/AJpQm3uMt3V7/P3eX5wr26uBhqULD6UT6vl9eSj1B7V+G9uFy+kky6HlcV5y6EUlzpU5SWrf3bOMczKa9UYOMNFKIFNX9KDsoQDgffkwkTMFFpPmRK8TyFpAqNLOJOSJkX7hkRkTqVxWJXmrcXp+/GpBclaW0nxDyRT/HvtyYuB4ymaGBpRJ3bGyQYDLbexc+HEsJrn++QCYwgHg4/kk9SrvDPRpR5fWfXAkr3iUoT/muUWlzy6BUYo1EJeCr+i7+nnTIMH8g++nKbK03b9CtPaLCvyQ0nwhgdWLP1MWSc5b2XZciwzhR49gwahlels0puBgc8tCKyJ0V3S4PpYQiIOz1cT3AuMEH4aEoeDx8BreULYvMlV7zc5ZlcaRJwmMFAtE3smlsNc/yi3S4t89EyYfHm1cw+gfPzP8YveDlAPT5qsHjlLubLq7d/zt2rD/PF7Pry6j2cv53PFig20iFIVkk6rcMOoqCSKJoi8evF7PI9fDh3kXfF5no5+uviUoPl9dViDqv4jndyoUPZu+uZBO7jPPg8FbeWZKcVihaop/DgYcdlG5Z+QdxHtkLvJGnYyMPh33cHdRcQodFkTOqWr8mE0urEkPWKMS5X9FOLjwj2Szj4MFsuD/A+O7iYXb49kKUompUQJvZP/GLFSw7vuKf+f5DE/8MlEwAA"""
raw = gzip.decompress(base64.b64decode(data))
assert hashlib.sha256(raw).hexdigest() == "13cb9758a77c38388cf08ad73ab00e40601104e559d6fd619bd76e52715ce4e1", "sha mismatch"
name = "0402-sweet-gpu-a640-gmem-clear-store-smoke.patch"
cands = [os.path.join(d, "xnu", "patches-26", name), os.path.join(d, "patches-26", name), os.path.join(d, name)]
out = next((p for p in cands if os.path.isdir(os.path.dirname(p))), cands[-1])
open(out, "wb").write(raw)
print("wrote", out, len(raw), hashlib.sha256(raw).hexdigest())
PY
