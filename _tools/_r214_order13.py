# -*- coding: utf-8 -*-
"""R214 班3 抽检：8 件换参数顺序（stub_first 反序）复测。"""
import json
import os
import subprocess
import sys

BASE = r"C:\Library\_Staging_Raw\2026-12-14"
pick = []
for tag in ("s10", "s11", "s12", "s13"):
    d = json.load(open(BASE + "\\r212_%s_written.json" % tag, encoding="utf-8"))
    for it in (d[0], d[len(d) // 2]):
        if os.path.exists(it["path"]):
            pick.append(it["path"])
print("抽检 %d 件" % len(pick))
for mode in ("--gate", "--order"):
    r = subprocess.run([sys.executable, r"C:\Library\_tools\_r180_gate.py", mode] + pick,
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    out = (r.stdout or "") + (r.stderr or "")
    print(mode, "->", out.strip().splitlines()[-1] if out.strip() else "(no output)")
