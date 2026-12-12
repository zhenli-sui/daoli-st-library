# -*- coding: utf-8 -*-
"""R182 批量装配器：把「族 + 参数」表编译成 _r180_lib.Q 规格，落盘并出 written.json。

用法:
  python _r182_build.py <batch_module.py> --cls C1 [--dry] [--skip a,b]
批模块导出 ITEMS = [(fam, name, cat, kind, desc, tags, vals[, consts]), ...]
"""
import io
import json
import os
import sys
import importlib.util

sys.path.insert(0, r"C:\Library\_tools")
import _r180_lib as LB
import _r180_gate as GT
import _r182_fam as FM
import _r182_cfam as CF
import _r182_hfam as HF
import _r182_ifam as IF
LB.VDATE = "2026-12-13"
FM.FAMS.update(CF.FAMS)
FM.FAMS.update(HF.FAMS)
FM.FAMS.update(IF.FAMS)

LIB = r"C:\Library"
TODAY = "2026-12-13"
BATCH_BACKUP = os.path.join(LIB, "_Staging_Raw", TODAY, "_prewrite_backup")


def load(mod):
    sp = importlib.util.spec_from_file_location("r182b_%d" % abs(hash(mod)), os.path.abspath(mod))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def mk(it):
    fam, nm, cat, kind, desc, tags, vals = it[0], it[1], it[2], it[3], it[4], it[5], it[6]
    consts = it[7] if len(it) > 7 else {}
    f = FM.FAMS[fam]
    v = dict(consts)
    v.update(vals)
    body = f["body"].replace("{F}", nm)
    if f.get("deps"):
        deps = f["deps"]
    else:
        deps = ("仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；"
                "无外部依赖，可单文件编译")
    return LB.Q(n=nm, cat=cat, kind=kind, desc=desc, ins=f["ins"], outs=f["outs"],
                body=body, py=f["py"], vec=v, tags=tags, sid="VS-" + nm,
                ret=f.get("ret", "REAL"), locs=f.get("locs", ()),
                origin="scenario-synth", deps=deps)


def main():
    a = sys.argv[1:]
    mods = [x for x in a if x.endswith(".py")]
    cls = a[a.index("--cls") + 1] if "--cls" in a else "C1"
    dry = "--dry" in a
    skip = set()
    if "--skip" in a:
        skip = set(x.strip() for x in a[a.index("--skip") + 1].split(",") if x.strip())

    specs = []
    for md in mods:
        m = load(md)
        items = [x for x in m.ITEMS if x[1] not in skip]
        print("   %s → 保留 %d/%d" % (os.path.basename(md), len(items), len(m.ITEMS)))
        specs.extend(mk(x) for x in items)

    bad = GT.collide(specs)
    print("撞名预检：候选 %d ｜ 命中 %d" % (len(specs), len(bad)))
    for nm, h in bad:
        print("   x %-46s %s" % (nm, " ; ".join(h)))
    if bad:
        return 2
    print("预检通过，开始落盘")
    out, seen = [], set()
    for i, s in enumerate(specs, 1):
        k = s["n"].lower()
        if k in seen:
            print("   !! 同批重名", s["n"])
            continue
        seen.add(k)
        p = os.path.join(LIB, s["cat"], s["n"] + ".st")
        if dry:
            print("   [dry] %-44s → %s" % (s["n"], s["cat"]))
            continue
        if os.path.exists(p):
            os.makedirs(BATCH_BACKUP, exist_ok=True)
            import shutil
            shutil.copy2(p, os.path.join(BATCH_BACKUP, os.path.basename(p) + ".%s.bak" % cls))
        path, acc = LB.emit(s, rnd="R182", cls=cls, seq=i)
        out.append(dict(name=s["n"], cat=s["cat"], path=path, tags=s["tags"], acc=acc,
                        origin=s["origin"], sid=s["sid"]))
    if dry:
        return 0
    jf = os.path.join(LIB, "_Staging_Raw", TODAY, "r182_written_%s.json" % cls)
    json.dump(out, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("写盘 %d 件 → %s" % (len(out), jf))
    return 0


if __name__ == "__main__":
    sys.exit(main())
