# -*- coding: utf-8 -*-
"""R208 班2 装配：37 件（批 F/G），D_LIST2 标记作者主创件。"""
import io
import json
import os
import shutil
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r180_lib as LB
import _r180_gate as GT
import _r207_build as B

LIB = r"C:\Library"
ROUND = "R208"
MODS = ["_r208_f.py", "_r208_g.py"]

D_LIST = set("""
FC_DL_FeedforwardDeadTimeLead FC_DL_ServoAccelFeedforward FC_DL_LoopScanRatioCheck
FC_DL_StepperMicrostepError FC_DL_CascadeDetuneRatio FC_DL_MotionBlendRadius
FC_DL_GaussSeidelResidual FC_DL_LagrangeErrorTerm FC_DL_MatrixTraceRatio
FC_DL_BsplineKnotSpan FC_DL_ValvePositionerHealthHunting FC_DL_MaintenanceBacklogDays
""".split())

specs, src = [], {}
for md in MODS:
    p = os.path.join(LIB, "_tools", md)
    for it in B.load(p).ITEMS:
        it["origin"] = "original-author" if it["n"] in D_LIST else "scenario-synth"
        specs.append(B.mk(it, ROUND, "scenario-synth"))
        src[it["n"]] = md[:-3]

bad = GT.collide(specs)
print("撞名二次闸：候选 %d ｜ 命中 %d" % (len(specs), len(bad)))
for nm, h in bad:
    print("   x %-44s %s" % (nm, " ; ".join(h)))
if bad:
    sys.exit(2)

out, seen = [], set()
for i, s in enumerate(specs, 1):
    if s["n"].lower() in seen:
        print("   !! 同批重名", s["n"])
        continue
    seen.add(s["n"].lower())
    p = os.path.join(LIB, s["cat"], s["n"] + ".st")
    if os.path.exists(p):
        os.makedirs(B.BACKUP, exist_ok=True)
        shutil.copy2(p, os.path.join(B.BACKUP, os.path.basename(p) + ".R208.bak"))
    path, acc = LB.emit(s, rnd=ROUND, cls="MIXED", seq=i)
    out.append(dict(name=s["n"], cat=s["cat"], path=path, tags=s["tags"], acc=acc,
                    origin=s["origin"], sid=s["sid"], fam=src.get(s["n"])))

jf = os.path.join(LIB, "_Staging_Raw", "2026-12-14", "r208_b2_written.json")
json.dump(out, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
nc = sum(1 for x in out if x["origin"] == "scenario-synth")
print("写盘 %d 件 -> %s" % (len(out), jf))
print("C 虚拟场景 %d | D AUTHOR %d" % (nc, len(out) - nc))
