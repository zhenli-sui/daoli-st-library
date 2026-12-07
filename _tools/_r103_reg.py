import json, os, datetime, io

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
JSONL = os.path.join(LIB, "_AI_Training_Dataset", "daoli_st_sft_dataset.jsonl")
TGT = os.path.join(LIB, "_Staging_Raw", "2026-12-01", "r103_targets.json")
NOW = datetime.datetime.now().astimezone().isoformat(timespec="seconds")

t = json.load(io.open(TGT, encoding="utf-8"))
d = json.load(io.open(REG, encoding="utf-8"))
have = {c["name"] for c in d["components"]}

FAMILY_TAG = {
    "CasterOsc": "连铸结晶器非正弦振动与二冷水量",
    "SmtMount": "SMT 表面贴装",
    "AsphaltMix": "沥青混合料配合比与马歇尔指标",
    "AsuPlant": "空分装置深冷精馏与膨胀机",
    "SaltCryst": "真空制盐蒸发结晶与盐浆密度",
}

added, skipped = [], []
for x in t:
    if x["name"] in have:
        skipped.append(x["name"])
        continue
    p = os.path.join(LIB, x["category"], x["name"] + ".st")
    n = sum(1 for _ in io.open(p, encoding="utf-8", errors="ignore"))
    comp = {
        "name": x["name"],
        "category": x["category"],
        "type": x["kind"],
        "file_path": p,
        "function_tags": ["r103", "自研原创/行业族-" + FAMILY_TAG.get(x["family"], x["family"]), "factory", x["complexity"].lower()],
        "complexity": x["complexity"],
        "lines": n,
        "l2_status": "l2-pass",
        "registered_at": NOW,
        "origin": {
            "mode": "internal",
            "source": "道莅原创（clean-room 自研）",
            "license": "MIT",
            "ref_tag": "R103-" + x["category"],
        },
        "round": "R103",
        "description": x.get("purpose", ""),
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
d["version"] = "v2.93.0"
d["library_version"] = "2.93.0"
io.open(REG, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))

# JSONL append
lines = []
for c in added:
    body = io.open(c["file_path"], encoding="utf-8", errors="ignore").read()
    lines.append(json.dumps({
        "name": c["name"],
        "category": c["category"],
        "type": c["type"],
        "complexity": c["complexity"],
        "lines": c["lines"],
        "round": "R103",
        "license": "MIT",
        "instruction": "按道莅编码规范编写 IEC 61131-3 ST 实现，满足 R1~R24 红线与出口安全闸要求。",
        "output": body,
    }, ensure_ascii=False))
with io.open(JSONL, "a", encoding="utf-8", newline="\n") as f:
    for l in lines:
        f.write(l + "\n")

print("added", len(added), "skipped", len(skipped))
print("total_components", d["total_components"])
print("counts", cnt)
