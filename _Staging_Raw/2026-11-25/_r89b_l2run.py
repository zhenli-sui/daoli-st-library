#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R89 正式 L2 串行裁决：逐件独立进程调用 l2_check.py（jobs=1，严禁并行）。"""
import json
import os
import re
import subprocess
import sys
import time

STAGE = r"C:\Library\_Staging_Raw\2026-11-25"
PY = sys.executable
L2 = r"C:\Library\_tools\l2_check.py"


def main():
    rows = json.load(open(os.path.join(STAGE, "_r89_filelist.json"), encoding="utf-8"))
    out = []
    t0 = time.time()
    for i, r in enumerate(rows, 1):
        ts = time.time()
        p = subprocess.run([PY, L2, r["path"]], capture_output=True, text=True,
                           encoding="utf-8", errors="ignore", cwd=r"C:\Library")
        dt = time.time() - ts
        txt = (p.stdout or "") + (p.stderr or "")
        m = re.search(r"PASS=(\d+) FAIL=(\d+) TOTAL=(\d+)", txt)
        npass = int(m.group(1)) if m else -1
        code = ""
        for line in txt.splitlines():
            if line.startswith("FAIL "):
                mm = re.search(r"error\[(E\d+)\]:\s*([^\n]*)", line)
                if mm:
                    code = "%s %s" % (mm.group(1), mm.group(2).strip()[:110])
                else:
                    code = line.strip()[:140]
                break
        verdict = "PASS" if (npass == 1 and p.returncode == 0) else "FAIL"
        if p.returncode == 2:
            verdict = "ENVFAIL"
        rec = {"i": i, "cat": r["cat"], "name": r["name"], "path": r["path"],
               "verdict": verdict, "code": code, "rc": p.returncode, "sec": round(dt, 2)}
        out.append(rec)
        print("%2d/%d %-34s %-4s %-6.2fs %s" % (i, len(rows), r["name"], verdict, dt, code), flush=True)
    el = time.time() - t0
    json.dump({"elapsed_sec": round(el, 2), "jobs": 1, "items": out},
              open(os.path.join(STAGE, "_r89b_l2_raw.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    npass = sum(1 for r in out if r["verdict"] == "PASS")
    print("TOTAL=%d PASS=%d FAIL=%d ELAPSED=%.2fs" % (len(out), npass, len(out) - npass, el))


if __name__ == "__main__":
    main()
