# -*- coding: utf-8 -*-
"""R212 逐件过闸：读 written.json，单进程串行逐件 plc --check，stdout/stderr 同读。"""
import io
import json
import os
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r180_gate as GT

TODAY = "2026-12-14"
tags = [a for a in sys.argv[1:] if not a.startswith("-")]
tot = ok = 0
fails = []
for tg in tags:
    wf = os.path.join(r"C:\Library\_Staging_Raw", TODAY, "r213_%s_written.json" % tg)
    items = json.load(io.open(wf, encoding="utf-8"))
    for it in items:
        tot += 1
        r = GT.check(it["path"])
        if r["ok"]:
            ok += 1
        else:
            fails.append(r)
            print("FAIL %-44s %s" % (it["name"], r.get("why")))
            for e in r.get("errs", [])[:3]:
                print("      ", e)
            for l in r.get("locs", [])[:3]:
                print("      ", l)
print("== gate: %d/%d PASS" % (ok, tot))
sys.exit(0 if ok == tot else 1)
