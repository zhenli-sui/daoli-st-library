#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R93 返修复裁：串行逐件 L2 驱动。
用法: python _r93_regate.py <listfile> <outjson>
逐件调用 l2_check 的 check_one（jobs=1 语义，单进程串行），输出逐件结果。
不修改被测源文件、不修改工具。
"""
import json
import os
import sys
import time

sys.path.insert(0, r"C:\Library\_tools")
import l2_check as L


def main():
    listfile, outjson = sys.argv[1], sys.argv[2]
    targets = [l.strip() for l in open(listfile, encoding="utf-8") if l.strip()]
    reg = L.load_registry()
    ifaces, exc = L.all_interfaces(use_cache=True, force=False)
    print("ifaces=%d excluded=%d targets=%d jobs=1(serial)" % (len(ifaces), len(exc), len(targets)))
    results = []
    for i, t in enumerate(targets, 1):
        t0 = time.time()
        r = L.check_one(t, reg, ifaces)
        r["seq"] = i
        r["sec"] = round(time.time() - t0, 2)
        results.append(r)
        print("[%02d/%02d] %-42s %s %5.2fs %s" % (
            i, len(targets), r["name"], "PASS" if r["pass"] else "FAIL",
            r["sec"], r["first_error"]), flush=True)
    npass = sum(1 for r in results if r["pass"])
    with open(outjson, "w", encoding="utf-8") as f:
        json.dump({"round": "R93", "gate": "L2", "jobs": 1, "compiler": L.RUSTY,
                   "total": len(results), "pass": npass, "fail": len(results) - npass,
                   "iface_ok": len(ifaces),
                   "iface_excluded": [os.path.basename(x) for x in exc],
                   "results": results}, f, ensure_ascii=False, indent=1)
    print("PASS=%d FAIL=%d TOTAL=%d -> %s" % (npass, len(results) - npass, len(results), outjson))
    return 0 if npass == len(results) else 1


if __name__ == "__main__":
    sys.exit(main())
