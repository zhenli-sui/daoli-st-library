# -*- coding: utf-8 -*-
"""R198 登记：二次查重（全表 L1 名称全等 + L2 去前缀 + L2b 子串容纳）后写 INDEX_REGISTRY.json。"""
import io
import json
import os
import shutil
import sys
from datetime import datetime, timezone, timedelta

LIB = r"C:\Library"
BASE = os.path.join(LIB, "_Staging_Raw", "2026-12-13")
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
CST = timezone(timedelta(hours=8))

SRC = {
    "scenario-synth": "道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 {sid}；"
                      "设备与工况为自设虚拟场景，未复制任何第三方代码）",
    "original-author": "道莅自研 · clean-room 自写（自研件 original-author；"
                       "按公开工程算法与行业惯例独立实现，未复制任何第三方代码）",
}


def core(n):
    s = n.upper()
    for p in ("FC_DL_", "FB_DL_", "DL_"):
        if s.startswith(p):
            s = s[len(p):]
    return s


def main():
    items = []
    for f, rd in (("r183_written_R201C.json", "R201-MIXED-C"),
                  ("r183_written_R201D.json", "R201-MIXED-D")):
        for x in json.load(io.open(os.path.join(BASE, f), encoding="utf-8")):
            x["round"] = rd
            items.append(x)

    shutil.copy2(REG, os.path.join(BASE, "INDEX_REGISTRY.bak_preR201.json"))
    reg = json.load(io.open(REG, encoding="utf-8"))
    comps = [c for c in reg["components"] if isinstance(c, dict)]
    have = {}
    cores = []
    coremap = {}
    for c in comps:
        have[c["name"].lower()] = c["name"]
        cores.append((core(c["name"]), c["name"]))
        coremap[core(c["name"])] = c["name"]

    now = datetime.now(CST).replace(microsecond=0).isoformat()
    added, skip = [], []
    for x in items:
        nm = x["name"]
        k = nm.lower()
        cr = core(nm)
        hit = None
        if k in have:
            hit = "L1 名称全等→" + have[k]
        elif cr in coremap:
            hit = "L2 去前缀同名→" + coremap[cr]
        else:
            for c2, n2 in cores:
                if len(c2) >= 12 and (c2 in cr or cr in c2):
                    hit = "L2b 子串容纳→" + n2
                    break
        if hit:
            skip.append((nm, hit))
            continue
        path = x["path"]
        lines = sum(1 for _ in io.open(path, encoding="utf-8"))
        cmplx = "C1" if lines <= 60 else ("C2" if lines <= 100 else "C3")
        mode = x["origin"]
        comps.append({
            "name": nm,
            "category": x["cat"],
            "type": "FC",
            "file_path": path,
            "function_tags": list(x["tags"]),
            "complexity": cmplx,
            "lines": lines,
            "l2_status": "l2-pass",
            "registered_at": now,
            "origin": {"mode": mode, "source": SRC[mode].format(sid=x["sid"]),
                       "license": "MIT", "ref_tag": x["round"]},
            "round": x["round"],
            "description": "%s 件：%s（%s）" % (x["round"], nm, "、".join(x["tags"][:2])),
            "_key": "".join(ch for ch in nm.upper() if ch.isalnum()),
            "_t": "T2",
        })
        added.append(nm)

    reg["components"] = comps
    reg["total_components"] = len(comps)
    reg["total"] = len(comps)
    reg["last_updated"] = now
    cnt = {}
    for c in comps:
        cnt[c["category"]] = cnt.get(c["category"], 0) + 1
    reg["counts"] = cnt
    v = str(reg.get("version", "v3.0.0")).lstrip("v").split(".")
    v[-1] = str(int(v[-1]) + 1)
    reg["version"] = "v" + ".".join(v)

    json.dump(reg, io.open(REG, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("登记 %d 件 ｜ skip %d ｜ registry %d → %d ｜ version %s"
          % (len(added), len(skip), len(comps) - len(added), len(comps), reg["version"]))
    for nm, h in skip:
        print("   skip %-44s %s" % (nm, h))
    return 0 if not skip else 1


if __name__ == "__main__":
    sys.exit(main())
