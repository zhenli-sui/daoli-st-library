# -*- coding: utf-8 -*-
"""R95 返修复裁驱动：逐件调用 dl_gate.py CLI 取 L1 结论（不内联判据，保证可复现）。"""
import json, os, subprocess, sys

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-11-25")
GATE = os.path.join(LIB, "_tools", "dl_gate.py")

cats = ["DL_Motion", "DL_Algo", "DL_Base", "DL_Device"]
targets = json.load(open(os.path.join(STG, "r95_targets.json"), encoding="utf-8"))
if isinstance(targets, dict):
    targets = targets.get("targets") or targets.get("files") or targets.get("components")

files = []
for t in targets:
    if isinstance(t, str):
        files.append(t if os.path.isabs(t) else os.path.join(LIB, t))
    else:
        nm = t.get("name"); cat = t.get("category")
        files.append(t.get("file_path") or os.path.join(LIB, cat, nm + ".st"))
files = [f for f in files if f.endswith(".st")]
print("targets:", len(files))

out = os.path.join(STG, "_r95rc_l1tmp.json")
res = []
for f in files:
    p = subprocess.run([sys.executable, GATE, "--file", f, "--round", "R95RC",
                        "--json-out", out], capture_output=True, text=True,
                       encoding="utf-8", errors="ignore")
    d = json.load(open(out, encoding="utf-8"))
    r = d["results"][0]
    hard = [i for i in r["issues"] if i["level"] in ("BLOCK", "MAJOR")]
    res.append({"file": os.path.relpath(f, LIB), "name": r["name"], "verdict": r["verdict"],
                "issues": r["issues"], "hard": hard,
                "codes": sorted({i["code"] for i in hard})})
    print("%-8s %-38s %s" % (r["verdict"], r["name"], ",".join(sorted({i["code"] for i in hard}))[:70]))

json.dump({"total": len(res), "pass": sum(1 for x in res if x["verdict"] == "PASS"),
           "major": sum(1 for x in res if x["verdict"] == "MAJOR"),
           "block": sum(1 for x in res if x["verdict"] == "BLOCK"),
           "results": res}, open(os.path.join(STG, "_r95rc_l1.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("L1 pass/major/block:", sum(1 for x in res if x["verdict"] == "PASS"),
      sum(1 for x in res if x["verdict"] == "MAJOR"), sum(1 for x in res if x["verdict"] == "BLOCK"))
