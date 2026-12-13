# -*- coding: utf-8 -*-
"""R211 定点推 main（REST）：300 件 .st + registry + AUTHOR_LOG + 战报 + 本轮工具与规格表。"""
import base64
import io
import json
import os
import shutil
import time
import urllib.error
import urllib.request

TOK = open(r"C:/Library/_tools/.gh_token").read().strip()
API = "https://api.github.com/repos/zhenli-sui/daoli-st-library"
H = {"Authorization": "Bearer " + TOK, "Accept": "application/vnd.github+json",
     "User-Agent": "daoli-pin", "Content-Type": "application/json"}
LIB = r"C:\Library"


def api(method, url, payload=None, tries=3):
    last = None
    for k in range(tries):
        data = json.dumps(payload).encode() if payload is not None else None
        req = urllib.request.Request(API + url, data=data, headers=H, method=method)
        try:
            with urllib.request.urlopen(req, timeout=180) as r:
                return json.loads(r.read().decode() or "{}")
        except urllib.error.HTTPError as e:
            last = "HTTP %d %s" % (e.code, e.read().decode(errors="ignore")[:160])
            if e.code in (401, 403, 429, 500, 502, 503, 504):
                time.sleep(2 + 3 * k)
                continue
            raise
        except Exception as e:
            last = "EXC %s" % e
            time.sleep(2 + 3 * k)
    raise RuntimeError("api fail %s %s -> %s" % (method, url, last))


STG = os.path.join(LIB, "_Staging_Raw", "2026-12-14")
rows = []
for nm in ["r211_a1", "r211_a2", "r211_a3", "r211_a4", "r211_a5", "r211_a6",
           "r211_b1", "r211_b2", "r211_b3"]:
    p = os.path.join(STG, nm + "_written.json")
    if os.path.exists(p):
        rows += json.load(io.open(p, encoding="utf-8"))
files = [x["path"].replace(LIB + "\\", "").replace("\\", "/") for x in rows]
files += ["INDEX_REGISTRY.json", "AUTHOR_LOG.md",
          "_Staging_Raw/2026-12-14/BATTLE_REPORT_MIXED_0424.md"]
for nm in ["r211_a1", "r211_a2", "r211_a3", "r211_a4", "r211_a5", "r211_a6",
           "r211_b1", "r211_b2", "r211_b3"]:
    files.append("_Staging_Raw/2026-12-14/%s_written.json" % nm)
for nm in ["r211_reg", "r211_reg_b2", "r211_reg_b3"]:
    files.append("_Staging_Raw/2026-12-14/%s.json" % nm)
files += ["_tools/_r208_lib.py", "_tools/_r205_verify.py", "_tools/_r180_gate.py",
          "_tools/_r211_build.py", "_tools/_r211_a1.py", "_tools/_r211_a2.py",
          "_tools/_r211_a3.py", "_tools/_r211_a4.py", "_tools/_r211_a5.py",
          "_tools/_r211_a6.py", "_tools/_r211_b1.py", "_tools/_r211_b2.py",
          "_tools/_r211_b3.py", "_tools/_r211_probe1.py", "_tools/_r211_probe2.py",
          "_tools/_r211_probe3.py", "_tools/_r211_probe4.py", "_tools/_r211_push.py"]
seen, uniq = set(), []
for f in files:
    if f not in seen:
        seen.add(f)
        uniq.append(f)
files = uniq
print("target files:", len(files), flush=True)

bak = os.path.join(STG, "INDEX_REGISTRY.bak_preR211push.json")
shutil.copy2(os.path.join(LIB, "INDEX_REGISTRY.json"), bak)

entries, miss = [], 0
for rel in files:
    fp = os.path.join(LIB, rel.replace("/", os.sep))
    if not os.path.exists(fp):
        print("MISS", rel, flush=True)
        miss += 1
        continue
    raw = open(fp, "rb").read()
    blob = api("POST", "/git/blobs", {"content": base64.b64encode(raw).decode(), "encoding": "base64"})
    entries.append({"path": rel, "mode": "100644", "type": "blob", "sha": blob["sha"]})

ref = api("GET", "/git/ref/heads/main")
base = api("GET", "/git/commits/" + ref["object"]["sha"])
tree = api("POST", "/git/trees", {"base_tree": base["tree"]["sha"], "tree": entries})
commit = api("POST", "/git/commits",
             {"message": "R211 MIXED x3 shifts: +300 independent semantics (C190/D110, A0/B0); "
                         "registry 9465->9765, unique 8841->9141; buckets B1+72 B2+17 B3+17 B4+2 B5+2 B6+157 B7+33 B8+0; "
                         "300/300 compile gate, 24/24 order retest, 4/4 negative controls, "
                         "300/300 dual-implementation (worst 4.44e-16), 788 aux assertions 0 out-of-range, 0 header mismatch; "
                         "483 candidates 159 collisions all domain-swapped/dropped, landing gate caught 0 more, no rename padding; "
                         "3 self-corrections (aux bound too tight, aux referenced intermediate vars, L2b collision dropped whole topic)",
              "tree": tree["sha"], "parents": [ref["object"]["sha"]]})
api("PATCH", "/git/refs/heads/main", {"sha": commit["sha"], "force": True})
print("PUSHED main ->", commit["sha"], "entries", len(entries), "miss", miss, flush=True)

chk = 0
sample = [e for e in entries if e["path"].endswith(".st")][:6]
for e in sample:
    b = api("GET", "/git/blobs/" + e["sha"])
    local = open(os.path.join(LIB, e["path"].replace("/", os.sep)), "rb").read()
    if b.get("size") == len(local):
        chk += 1
print("remote verify", chk, "/ 6", flush=True)
