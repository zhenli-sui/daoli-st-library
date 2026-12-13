# -*- coding: utf-8 -*-
"""R210 班装配器：按模块装配（C=DL_Process/DL_Device，D=其余子库）+ 备份 + written.json。"""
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
ROUND = "R211"
TODAY = "2026-12-14"
TAG = sys.argv[1]
MODS = [x for x in sys.argv[2:] if x.endswith(".py")]
C_CATS = ("DL_Process", "DL_Device")

specs, src = [], {}
for md in MODS:
    p = os.path.join(LIB, "_tools", md) if not os.path.isabs(md) else md
    for it in B.load(p).ITEMS:
        org = "scenario-synth" if it["cat"] in C_CATS else "original-author"
        it = dict(it)
        it["origin"] = org
        specs.append(B.mk(it, ROUND, org))
        src[it["n"]] = os.path.basename(p)[:-3]

bad = GT.collide(specs)
print("撞名二次闸：候选 %d ｜ 命中 %d" % (len(specs), len(bad)))
for nm, h in bad:
    print("   x %-44s %s" % (nm, " ; ".join(h)))
if bad:
    sys.exit(2)

os.makedirs(os.path.join(LIB, "_Staging_Raw", TODAY), exist_ok=True)
out, seen = [], set()
for i, s in enumerate(specs, 1):
    if s["n"].lower() in seen:
        print("   !! 同批重名", s["n"])
        continue
    seen.add(s["n"].lower())
    p = os.path.join(LIB, s["cat"], s["n"] + ".st")
    if os.path.exists(p):
        os.makedirs(B.BACKUP, exist_ok=True)
        shutil.copy2(p, os.path.join(B.BACKUP, os.path.basename(p) + "." + ROUND + ".bak"))
        print("   [bak] 已备份既有件", os.path.basename(p))
    path, acc = LB.emit(s, rnd=ROUND, cls="MIXED", seq=i)
    out.append(dict(name=s["n"], cat=s["cat"], path=path, tags=s["tags"], acc=acc,
                    origin=s["origin"], sid=s["sid"], fam=src.get(s["n"])))

jf = os.path.join(LIB, "_Staging_Raw", TODAY, "r211_%s_written.json" % TAG)
json.dump(out, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
nc = sum(1 for x in out if x["origin"] == "scenario-synth")
print("写盘 %d 件 → %s" % (len(out), jf))
print("C 虚拟场景 %d ｜ D AUTHOR %d" % (nc, len(out) - nc))
