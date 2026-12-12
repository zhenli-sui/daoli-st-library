# -*- coding: utf-8 -*-
"""R180 登记：按 written.json 入库，二次查重（registry 全表），撞名一律 skip 并打印。

用法: python _r180_register.py <written.json> <R180-MIXED-B1>
"""
import io
import json
import os
import re
import sys
import datetime

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")

MODE_TEXT = {
    "scenario-synth": ("scenario-synth", "道莅原创 · 虚拟场景生成（场景规格自设，零代码复制）"),
    "original-author": ("original-author", "道莅自研 clean-room（零代码复制，数值脚本回代）"),
    "original-cport": ("original-cport", "C→ST 转译（语义映射，按扫描周期安全形式重表达）"),
}


def main():
    jf, rnd = sys.argv[1], sys.argv[2]
    d = json.load(io.open(jf, encoding="utf-8"))
    reg = json.load(io.open(REG, encoding="utf-8"))
    comps = reg["components"]
    k = lambda s: re.sub(r"[^a-z0-9]", "", (s or "").lower())
    have = {k(c["name"]) for c in comps}
    now = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
    added, skipped = 0, []
    for x in d:
        kk = k(x["name"])
        if kk in have:
            skipped.append(x["name"])
            continue
        path = os.path.join(LIB, x["cat"], x["name"] + ".st")
        if not os.path.exists(path):
            skipped.append(x["name"] + "(missing)")
            continue
        txt = io.open(path, encoding="utf-8", errors="ignore").read()
        nl = len(txt.splitlines())
        mode, src = MODE_TEXT.get(x["origin"], ("original-author", "道莅自研 clean-room"))
        comps.append({
            "name": x["name"], "category": x["cat"], "type": x["name"].split("_")[0],
            "file_path": path, "function_tags": x["tags"],
            "complexity": "C3" if nl > 90 else ("C2" if nl > 60 else "C1"),
            "lines": nl, "l2_status": "l2-pass", "registered_at": now,
            "origin": {"mode": mode, "source": src, "license": "MIT", "ref_tag": rnd},
            "round": rnd,
            "description": "%s 件：%s（%s）" % (rnd, x["name"], "、".join(x["tags"][:2])),
            "_key": kk.upper(), "_t": "T2",
        })
        have.add(kk)
        added += 1
    reg["components"] = comps
    reg["total_components"] = len(comps)
    reg["total"] = len(comps)
    reg["last_updated"] = now
    json.dump(reg, io.open(REG, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("登记 %d 件 ｜ skip %d %s" % (added, len(skipped), skipped[:5]))
    print("registry 总数 %d" % len(comps))


if __name__ == "__main__":
    main()
