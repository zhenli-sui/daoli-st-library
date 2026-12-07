#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R93 L2 串行裁决驱动器。

严格串行：每件独立起一个 l2_check.py 进程（内部 jobs=1），逐件计时。
不得并发——RuSTy 1.0.8 多进程并发会凭空产生 E004 假阳性。
"""
import json
import os
import re
import subprocess
import sys
import time

LIB = r"C:\Library"
TOOLS = os.path.join(LIB, "_tools")
L2 = os.path.join(TOOLS, "l2_check.py")
STAGE = os.path.join(LIB, "_Staging_Raw", "2026-11-25")
TARGETS = os.path.join(STAGE, "r93_targets.json")
OUT = os.path.join(STAGE, "_r93_l2_serial.json")


def main():
    tg = json.load(open(TARGETS, encoding="utf-8"))
    results = []
    t0 = time.time()
    for x in tg:
        p = os.path.join(LIB, x["category"], x["name"] + ".st")
        a = time.time()
        proc = subprocess.run([sys.executable, L2, p], capture_output=True, text=True,
                              encoding="utf-8", errors="ignore", timeout=300)
        dur = time.time() - a
        out = (proc.stdout or "") + (proc.stderr or "")
        # 解析单件输出
        verdict = "PASS" if proc.returncode == 0 else ("FAIL" if proc.returncode == 1 else "ENVERR")
        err = ""
        m = re.search(r"^FAIL\s+\S+\s+(.*)$", out, re.M)
        if m:
            err = m.group(1).strip()
        if not err and proc.returncode != 0:
            for line in out.splitlines():
                if "error" in line.lower():
                    err = line.strip()[:160]
                    break
        rec = {"no": x["no"], "name": x["name"], "category": x["category"],
               "cmplx": x["cmplx"], "verdict": verdict, "rc": proc.returncode,
               "err": err, "sec": round(dur, 2), "raw_tail": out.strip().splitlines()[-3:]}
        results.append(rec)
        print("%2d %-38s %-4s %-46s %5.2fs" % (x["no"], x["name"], verdict, err[:46], dur), flush=True)
        # 增量落盘，防中途中断丢失
        json.dump({"total": len(results), "results": results},
                  open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    wall = time.time() - t0
    npass = sum(1 for r in results if r["verdict"] == "PASS")
    nfail = sum(1 for r in results if r["verdict"] == "FAIL")
    print("\nWALL=%.2fs  TOTAL=%d PASS=%d FAIL=%d AVG=%.2fs"
          % (wall, len(results), npass, nfail, wall / max(1, len(results))))
    json.dump({"total": len(results), "pass": npass, "fail": nfail,
               "wall_sec": round(wall, 2), "jobs": 1, "results": results},
              open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main())
