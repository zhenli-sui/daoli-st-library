# -*- coding: utf-8 -*-
"""R212 装配器 v3：同 v2，另把 src（C→ST 语义映射来源）透传到头注释。"""
import io
import json
import os
import re
import shutil
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r180_lib as LB
import _r180_gate as GT
import _r207_build as B

LIB = r"C:\Library"
ROUND = "R212"
TODAY = "2026-12-14"
TAG = sys.argv[1]
MODS = [x for x in sys.argv[2:] if x.endswith(".py")]
C_CATS = ("DL_Process", "DL_Device")


def expand_guards(it):
    sub = {}
    for nm, st, py, cm in it["asg"]:
        e = st
        for k in sorted(sub, key=len, reverse=True):
            e = re.sub(r"\b%s\b" % k, "(" + sub[k] + ")", e)
        sub[nm] = e
    gs = []
    for cond, cm in it["guards"]:
        c = cond
        for k in sorted(sub, key=len, reverse=True):
            c = re.sub(r"\b%s\b" % k, "(" + sub[k] + ")", c)
        gs.append((c, cm))
    it = dict(it)
    it["guards"] = gs
    return it


def mk3(it, rnd, origin):
    outs = list(it["outs"]) + [("bOk", "BOOL", "数据有效")]
    main_py = B.expand(it["asg"], it["ret"])
    body = B.body_of(it).replace("{F}", it["n"])
    return LB.Q(n=it["n"], cat=it["cat"], kind=it.get("kind", "FC（纯函数）"),
                desc=it["desc"], ins=it["ins"], outs=outs, body=body, py=main_py,
                vec=it["vec"], tags=it["tags"], sid="CP-" + it["n"], ret=it["ret"],
                locs=it.get("locs", ()), origin=it.get("origin", origin),
                src=it.get("src", ""), deps=it.get("deps") or B.DEFAULT_DEPS)


specs, src = [], {}
for md in MODS:
    p = os.path.join(LIB, "_tools", md) if not os.path.isabs(md) else md
    for it in B.load(p).ITEMS:
        org = it.get("origin") or ("scenario-synth" if it["cat"] in C_CATS else "original-author")
        it = expand_guards(dict(it))
        it["origin"] = org
        specs.append(mk3(it, ROUND, org))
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
    path, acc = LB.emit(s, rnd=ROUND, cls="MIXED", seq=i)
    out.append(dict(name=s["n"], cat=s["cat"], path=path, tags=s["tags"], acc=acc,
                    origin=s["origin"], sid=s["sid"], fam=src.get(s["n"])))

jf = os.path.join(LIB, "_Staging_Raw", TODAY, "r212_%s_written.json" % TAG)
json.dump(out, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
nc = sum(1 for x in out if x["origin"] == "scenario-synth")
nd = sum(1 for x in out if x["origin"] == "original-author")
print("写盘 %d 件 → %s" % (len(out), jf))
print("C 虚拟场景 %d ｜ D AUTHOR %d ｜ B 转译 %d" % (nc, nd, len(out) - nc - nd))
