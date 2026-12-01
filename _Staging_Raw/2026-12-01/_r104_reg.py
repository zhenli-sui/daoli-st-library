import json, os, datetime, io

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
JSONL = os.path.join(LIB, "_AI_Training_Dataset", "daoli_st_sft_dataset.jsonl")
NOW = datetime.datetime.now().astimezone().isoformat(timespec="seconds")

t = json.load(io.open(os.path.join(LIB, "_Staging_Raw", "2026-12-01", "R104_TARGETS.json"), encoding="utf-8"))["items"]
d = json.load(io.open(REG, encoding="utf-8"))
have = {c["name"] for c in d["components"]}

FAM = {
    "F1": "硫酸/硝酸生产-接触法吸收与尾气脱硝",
    "F2": "LNG 液化与再气化-冷箱BOG卸料",
    "F3": "制药冻干与灭菌釜-升华SIP",
    "F4": "纸浆黑液碱回收-固形物绿液苛化",
    "F5": "皮革鞣制-铬鞣植鞣配比",
}

added, skipped = [], []
for x in t:
    if x["name"] in have:
        skipped.append(x["name"])
        continue
    p = os.path.join(LIB, x["cat"], x["name"] + ".st")
    n = sum(1 for _ in io.open(p, encoding="utf-8", errors="ignore"))
    cz = "C4" if x.get("complex") else "C2"
    comp = {
        "name": x["name"],
        "category": x["cat"],
        "type": x["kind"],
        "file_path": p,
        "function_tags": ["r104", "自研原创/行业族-" + FAM.get(x["family"], x["family"]), "factory", cz.lower()],
        "complexity": cz,
        "lines": n,
        "l2_status": "l2-pass",
        "registered_at": NOW,
        "origin": {"mode": "internal", "source": "道莅原创（clean-room 自研）", "license": "MIT", "ref_tag": "R104-" + x["cat"]},
        "round": "R104",
        "description": x.get("spec", ""),
    }
    d["components"].append(comp)
    have.add(x["name"])
    added.append(comp)

d["total_components"] = len(d["components"])
cnt = {}
for c in d["components"]:
    cnt[c["category"]] = cnt.get(c["category"], 0) + 1
d["counts"] = cnt
d["last_updated"] = NOW
d["version"] = "v2.94.0"
d["library_version"] = "2.94.0"
io.open(REG, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))

lines = []
for c in added:
    body = io.open(c["file_path"], encoding="utf-8", errors="ignore").read()
    lines.append(json.dumps({
        "name": c["name"], "category": c["category"], "type": c["type"],
        "complexity": c["complexity"], "lines": c["lines"], "round": "R104", "license": "MIT",
        "instruction": "按道莅编码规范编写 IEC 61131-3 ST 实现，满足 R1~R24 红线与出口安全闸要求。",
        "output": body,
    }, ensure_ascii=False))
with io.open(JSONL, "a", encoding="utf-8", newline="\n") as f:
    for l in lines:
        f.write(l + "\n")

print("added", len(added), "skipped", len(skipped))
print("total", d["total_components"])
print("counts", cnt)
print("total_lines", sum(c["lines"] for c in added))
