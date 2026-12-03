# -*- coding: utf-8 -*-
"""R106 入库记账：回收 R105 孤儿在制件（磁盘有、registry 无、QG-1/QG-2 双 PASS）"""
import json, os, io, datetime, re, sys

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
JSONL = os.path.join(LIB, "_AI_Training_Dataset", "daoli_st_sft_dataset.jsonl")
NOW = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
ROUND = "R106"

FAMILY_TAG = {
    "Spectro": "近红外光谱建模与化学计量学",
    "PelletMill": "生物质制粒-环模压辊与调质冷却",
    "Airveyor": "气力输送-仓泵正压输送",
    "Methanol": "甲醇合成回路与精馏提纯",
    "RareEarth": "稀土溶剂萃取-皂化萃取反萃",
}


def fam_of(name):
    for k in FAMILY_TAG:
        if k in name:
            return k
    return "其他"


def read_header_desc(path):
    txt = io.open(path, encoding="utf-8", errors="ignore").read()
    m = re.search(r"功能描述\s*\(Function\)\s*:\s*(.+?)(?:\n \*|$)", txt)
    if m:
        return re.sub(r"\s+", " ", m.group(1)).strip(" ＊*")
    return ""


def main(allow):
    allow = set(allow)
    d = json.load(io.open(REG, encoding="utf-8"))
    have = {c["name"] for c in d["components"]}
    added, skipped = [], []
    for fp in sorted(allow):
        name = os.path.splitext(os.path.basename(fp))[0]
        if name in have:
            skipped.append(name + "(already)")
            continue
        if not os.path.exists(fp):
            skipped.append(name + "(missing)")
            continue
        cat = os.path.basename(os.path.dirname(fp))
        n = sum(1 for _ in io.open(fp, encoding="utf-8", errors="ignore"))
        kind = "FB" if name.startswith("FB_") else "FC"
        cx = "C4" if kind == "FB" else "C2"
        m = re.search(r"复杂度 \(Complexity\)\s*:\s*(C\d)", io.open(fp, encoding="utf-8", errors="ignore").read())
        if m:
            cx = m.group(1)
        comp = {
            "name": name,
            "category": cat,
            "type": kind,
            "file_path": fp,
            "function_tags": ["r106", "自研原创/行业族-" + FAMILY_TAG.get(fam_of(name), fam_of(name)),
                              "factory", cx.lower(), "recovered-r105"],
            "complexity": cx,
            "lines": n,
            "l2_status": "l2-pass",
            "registered_at": NOW,
            "origin": {"mode": "internal", "source": "道莅原创（clean-room 自研）",
                       "license": "MIT", "ref_tag": "R106-" + cat},
            "round": ROUND,
            "description": read_header_desc(fp),
        }
        d["components"].append(comp)
        have.add(name)
        added.append(comp)

    d["total_components"] = len(d["components"])
    cnt = {}
    for c in d["components"]:
        cnt[c["category"]] = cnt.get(c["category"], 0) + 1
    d["counts"] = cnt
    d["last_updated"] = NOW
    d["version"] = "v2.96.0"
    d["library_version"] = "2.96.0"
    io.open(REG, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))

    with io.open(JSONL, "a", encoding="utf-8", newline="\n") as f:
        for c in added:
            body = io.open(c["file_path"], encoding="utf-8", errors="ignore").read()
            f.write(json.dumps({
                "name": c["name"], "category": c["category"], "type": c["type"],
                "complexity": c["complexity"], "lines": c["lines"], "round": ROUND,
                "license": "MIT",
                "instruction": "按道莅编码规范编写 IEC 61131-3 ST 实现，满足 R1~R23 红线与出口安全闸要求。",
                "output": body,
            }, ensure_ascii=False) + "\n")

    print("ROUND", ROUND, "added", len(added), "skipped", len(skipped))
    print("total_components", d["total_components"], "counts", json.dumps(cnt, ensure_ascii=False))
    if skipped:
        print("skipped:", "; ".join(skipped))


if __name__ == "__main__":
    lst = json.load(io.open(sys.argv[1], encoding="utf-8"))
    main([os.path.join(LIB, p) if not os.path.isabs(p) else p for p in lst])
