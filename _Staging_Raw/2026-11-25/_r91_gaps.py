# -*- coding: utf-8 -*-
"""R91 二次取文本核验 defense_gaps（只在内存/临时目录，结束即删；不入库源码）。"""
import io, json, os, re, sys, tarfile, tempfile, urllib.request, shutil
sys.path.insert(0, r"C:\Library\_tools")
import oss_harvest as H

REPOS = {"simatic-ax/LAxisCtrl": "8021419eb4da5c39c8e00c3ded7a4a48b6470e76",
         "pcdshub/lcls-twincat-general": "071073654b7b9118ea7882df0070901093ffb7d0",
         "ThorstenBrach/SRCI_CLIENT_PLC": "906d87a5fbbd554a665549e6bb18b37698138682"}
UA = {"User-Agent": "daoli-oss-hunter/1.0"}
TMP = tempfile.mkdtemp(prefix="r91b_", dir=r"C:\Library\_Staging_Raw\2026-11-25")
out = {}

def get(u):
    r = urllib.request.Request(u, headers=UA)
    with urllib.request.urlopen(r, timeout=120) as resp:
        return resp.read()

for full, sha in REPOS.items():
    name = full.split("/")[1]
    blob = get("https://codeload.github.com/%s/tar.gz/%s" % (full, sha))
    d = os.path.join(TMP, name); os.makedirs(d, exist_ok=True)
    tf = tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz"); tf.extractall(d); tf.close()
    root = os.path.join(d, os.listdir(d)[0])
    for dp, _, fs in os.walk(root):
        for f in fs:
            if not f.lower().endswith(H.ST_EXT): continue
            p = os.path.join(dp, f)
            try: txt = H.unwrap_tc_xml(open(p, encoding="utf-8", errors="replace").read())
            except Exception: continue
            for s in H.extract_signatures(txt, os.path.relpath(p, root).replace("\\", "/")):
                out[(full, s["name"])] = {"gaps": H.gaps_of(txt), "sig": ", ".join(s["inputs"][:8])}
    shutil.rmtree(d, ignore_errors=True)
shutil.rmtree(TMP, ignore_errors=True)

json.dump({"%s|%s" % k: v for k, v in out.items()},
          open(r"C:\Library\_Staging_Raw\2026-11-25\_r91_gaps.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("collected", len(out), "| tmp removed:", not os.path.exists(TMP))
