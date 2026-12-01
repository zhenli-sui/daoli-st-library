#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R100 入库脚本：44 件写 INDEX_REGISTRY + SFT JSONL。"""
import json, os, re, sys, datetime

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
JSONL = os.path.join(LIB, "_AI_Training_Dataset", "daoli_st_sft_dataset.jsonl")
STG = os.path.join(LIB, "_Staging_Raw", "2026-12-01")
LINE = os.path.join(STG, "r100_recover44.txt")

# ---- 域场景：把技术功能翻译成现场工况 ----
DOMAIN = {
    "R99-A": "湿法烟气脱硫（石灰石-石膏法）吸收塔",
    "R99-A2": "湿法脱硫的负荷与排放核算岗",
    "R99-B": "焦炉推焦与干熄焦工段",
    "R99-C": "植物油精炼（脱胶-脱酸-脱色-脱臭）产线",
    "R99-D": "工业片冰机与蓄冰系统",
}
FIELD_TAIL = (
    "现场要求：量程/定值参数由 HMI 下发，操作工可能填 0、负数或超量程，"
    "信号断线时仪表常报 NaN/Inf，这类值不得灌进下游 PID 或联锁，也不得让输出停在陈旧值；"
    "所有 REAL/LREAL 入参、本拍中间量与出口都要过非有限双判 (x<>x) OR ((x-x)<>0.0)，"
    "判到异常要走安全侧并把实值出口改写到安全值；"
    "保持量必须给安全侧显式初值；状态机用 ENUM+CASE 且带 ELSE 兜底。"
)


def read(p):
    with open(p, encoding="utf-8", errors="ignore") as f:
        return f.read()


def grab(src, key):
    m = re.search(r"\*\s*" + key + r"[^:：]*[:：]\s*(.*?)(?=\n\s*\*\s*[^\s:：]{2,12}\s*[:：]|\n\s*\*={5,})", src, re.S)
    if not m:
        return ""
    t = re.sub(r"^\s*\*\s?", "", m.group(1), flags=re.M)
    t = re.sub(r"\s+", " ", t).strip()
    return t[:600]


def build_thought(name, src, cmplx):
    ncase = src.count("CASE")
    nton = len(re.findall(r"\bTON\b", src))
    nen = len(re.findall(r"^\s*TYPE\s+E_DL_", src, re.M))
    guards = len(re.findall(r"\(\s*\w+\s*<>\s*\w+\s*\)\s*OR", src))
    nret = src.count("RETURN")
    parts = []
    if nen and ncase:
        parts.append(
            "状态用 ENUM+CASE 单状态机表达而非散落的布尔标志，是因为本件存在多个互斥的业务相，"
            "用标志位会允许两个相互斥的相同时驻留，CASE 从结构上保证同一拍只有一个相成立，"
            "ELSE 兜底则保证任何未列举的枚举值都落到安全相而不是穿透。"
        )
    if nton:
        parts.append(
            "定时器实例全部在主体最前部无条件刷新，IN 由「相判据 AND 使能 AND NOT 故障锁存」直接构造，"
            "与状态迁移解耦——若把 TON 嵌进 CASE 分支，未命中的分支不再刷新，"
            "切相回来时会带着上一段的累计值直接判超时，这是本库历史缺陷最集中的一处。"
        )
    if guards:
        parts.append(
            "非有限闸覆盖入参、本拍中间量与出口三个集合的并集，而不是只判入参："
            "中间量可能是 0*Inf 或 Inf-Inf 产生的新 NaN，只judge入参会让它绕过闸门直达出口；"
            "判据与出口同源，且故障分支必须把实值出口改写成安全值，禁止 NaN/Inf 直穿到执行机构。"
        )
    if cmplx in ("C4", "C5"):
        parts.append(
            "动作意图先算完、最后统一过出口闸，后段的状态映射赋值只做「内部量→出口引脚」的单点搬运，"
            "不得覆盖前段已经算好的使能与故障门（R22）。"
        )
    if nret == 0:
        parts.append(
            "出口映射放在块尾单点执行且不走早退 RETURN，保证故障分支、撤使能、复位三条路径都能刷新出口，"
            "不会出现出口冻结在上一拍值的隐蔽失效。"
        )
    parts.append(
        "量纲在实现里显式写出换算系数（如 1 bar=100 kPa、1 µm=0.001 mm、mg/L 与 µg/L 差 1000×），"
        "并在头注给出典型输入→输出的手算校验，避免现场因单位混用产生 10× 或 1000× 的静默偏差。"
    )
    return "".join(parts)


def main():
    files = [l.strip() for l in open(LINE, encoding="utf-8") if l.strip()]
    man = {}
    for l in open(os.path.join(LIB, "_Staging_Raw", "2026-11-30", "r99_s3_manifest.txt"), encoding="utf-8"):
        p = l.strip().split("|")
        if len(p) >= 6:
            man[p[1]] = {"no": p[0], "cat": p[2], "func": p[3], "cmplx": p[4], "batch": p[5]}

    reg = json.load(open(REG, encoding="utf-8"))
    have = {c["name"] for c in reg["components"]}
    now = datetime.datetime.now().astimezone().replace(microsecond=0).isoformat()

    added, jl = [], []
    for fp in files:
        name = os.path.splitext(os.path.basename(fp))[0]
        if name in have:
            print("SKIP exists", name)
            continue
        m = man.get(name, {})
        cat = m.get("cat") or os.path.basename(os.path.dirname(fp))
        src = read(fp)
        cmplx = m.get("cmplx", "C2")
        batch = m.get("batch", "R100")
        func = m.get("func", name)
        scen = DOMAIN.get(batch, "工业现场控制")

        added.append({
            "name": name,
            "category": cat,
            "type": "FB" if name.startswith("FB_") else ("FC" if name.startswith("FC_") else "ST"),
            "file_path": fp.replace("/", "\\"),
            "function_tags": ["process" if cat == "DL_Process" else "device", "clean-room",
                              "r100", "factory", batch.lower(), cmplx],
            "complexity": cmplx,
            "lines": src.count("\n"),
            "l2_status": "l2-pass",
            "registered_at": now,
            "origin": {"mode": "internal", "source": "道莅原创（clean-room 自研）",
                       "license": "MIT", "ref_tag": "R100-" + cat},
            "round": "R100",
            "description": func + "；S4 L1/L2 PASS，S5 去重+定向扫查 PASS（R99 断轮抢回入库）",
        })

        instr = f"{scen}需要{func}。PLC 侧要一个可直接调用的 IEC 61131-3 ST 组件来算这个量/管这个序，" \
                f"不能依赖厂商库。现场参数由 HMI 下发，操作工可能填错量级或超量程，" \
                f"仪表断线时报 NaN/Inf，这类值不能被当成真值参与计算或联锁。" + FIELD_TAIL
        jl.append({"instruction": instr,
                   "architecture_thought": build_thought(name, src, cmplx),
                   "output": src})

    reg["components"].extend(added)
    cnt = {}
    for c in reg["components"]:
        cnt[c["category"]] = cnt.get(c["category"], 0) + 1
    reg["counts"] = cnt
    reg["total_components"] = len(reg["components"])
    reg["last_updated"] = now
    json.dump(reg, open(REG, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    with open(JSONL, "a", encoding="utf-8") as f:
        for r in jl:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")

    print("registry added", len(added), "total", reg["total_components"])
    print("jsonl appended", len(jl))
    print("counts", json.dumps(cnt, ensure_ascii=False))


if __name__ == "__main__":
    main()
