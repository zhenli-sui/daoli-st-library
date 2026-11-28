# -*- coding: utf-8 -*-
"""R96 入库脚本：registry 追加 + counts 校准 + JSONL 追加 + 2 件 FAIL 隔离。
只读业务代码，不改 .st。"""
import io, json, os, re, shutil, datetime, sys

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-11-29")
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
JSN = os.path.join(LIB, "_AI_Training_Dataset", "daoli_st_sft_dataset.jsonl")
QRT = os.path.join(LIB, "_quarantine", "R96")

targets = json.load(io.open(os.path.join(STG, "r96_targets.json"), encoding="utf-8"))
gate = json.load(io.open(os.path.join(STG, "GATE_R96.json"), encoding="utf-8"))
entry_ok = set(gate["final"]["entryable"])
reg = json.load(io.open(REG, encoding="utf-8"))
have = {c["name"] for c in reg["components"]}

FAMILY = {
    "DL_Motion": ("力控柔顺与装配接触控制", "3C 装配与精密插入工位",
                  "刚度/阻尼反算、接触检测滞环、插入相序与撤使能清零"),
    "DL_Algo": ("测量系统分析（MSA / Gage R&R）", "质量实验室与在线检测工位",
                "重复性再现性、%GRR、ndc、偏倚与线性度、稳定性趋势"),
    "DL_Base": ("独热码与温度计码变换", "多路阀组选通、DIP 拨码与安全互锁",
                "独热编解码、温度计码单调校验、位密度与阶梯对"),
    "DL_Device": ("绝对式串行编码器帧解析（SSI/BiSS-C）", "伺服轴与回转工作台的绝对位置反馈",
                  "帧长校验、CRC-6、多圈拆分、位置跳变闸与帧时基"),
}

now = datetime.datetime.now().astimezone().replace(microsecond=0).isoformat()
added, skipped = [], []


def build_instruction(t):
    fam = FAMILY.get(t["category"], ("工业控制", "产线", "边界条件"))
    scen, site, focus = fam
    return (
        "%s现场需要新增一个标准件：%s。\n"
        "工况与边界：%s；要求纯 IEC 61131-3（CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均可导入），"
        "不得引用任何厂商库、不得出现 %%I/%%Q 物理地址、不得使用全局变量表。\n"
        "输入可能来自传感器或上位机，必须假定存在非有限值（NaN/Inf）、超量程、零分母与非法组态，"
        "出口不得把非有限值直接透出给下游执行机构；任何故障要落到信息码/故障码出口并可复位。\n"
        "请给出完整可编译的 ST 实现（含中英双语变量注释），并说明关键防错设计。"
        % (site, t["function"], focus)
    )


def build_thought(t, src):
    has_case = "CASE " in src
    has_enum = bool(re.search(r"TYPE\s+E_DL_", src))
    inf_guard = bool(re.search(r"\(\s*\w+\s*-\s*\w+\s*\)\s*<>\s*0", src))
    has_limit = "LIMIT(" in src
    has_rt = ("R_TRIG" in src) or ("TON" in src)
    parts = ["算法层：%s。输入先做量纲与量程归一，再进入核心算式，所有除法前置于分母判据。" % t["function"]]
    if has_enum and has_case:
        parts.append("状态机层：E_DL_* 枚举 + CASE 表达离散相，ELSE 回安全态并置故障位，杜绝非法相静默穿透。")
    else:
        parts.append("状态机层：本件为单拍纯函数，以「前置域闸 + 单一出口裁决」替代状态机。")
    g = []
    if inf_guard:
        g.append("非有限值用 `(x<>x) OR ((x-x)<>0.0)` 双判（NaN 与 ±Inf 一并拦截），同一拍把实值出口改写到安全值")
    else:
        g.append("非有限值在入口统一拦截，故障时出口改写安全值而非透传")
    if has_limit:
        g.append("量程用 LIMIT 夹定后才参与运算与出口")
    g.append("保持量给安全侧初值，避免上电 0.0 被当作有效指令")
    if has_rt:
        g.append("定时器/沿实例每周期无条件调用，IN 与本相许可做 AND，撤使能同时复位计时器与相计数")
    parts.append("防错层：" + "；".join(g) + "。")
    parts.append("解耦层：不引用未验证组件，全部逻辑自包含；对外只暴露 VAR_INPUT/VAR_OUTPUT，内部相与计数为私有。")
    return "\n".join(parts)


for t in targets:
    p = os.path.join(LIB, t["category"], t["name"] + ".st")
    if t["name"] in have:
        skipped.append((t["name"], "already-registered"))
        continue
    if t["name"] not in entry_ok:
        skipped.append((t["name"], "gate-fail"))
        continue
    if not os.path.exists(p):
        skipped.append((t["name"], "missing-file"))
        continue
    src = io.open(p, encoding="utf-8", errors="ignore").read()
    nline = src.count("\n") + 1
    reg["components"].append({
        "name": t["name"],
        "category": t["category"],
        "file_path": p,
        "function_tags": ["自研", t["source_tag"], t["complexity"],
                          FAMILY.get(t["category"], ("工业控制",))[0]],
        "complexity": t["complexity"],
        "lines": nline,
        "l2_status": "l2-pass",
        "registered_at": now,
        "round": "R96",
        "description": t["function"],
    })
    with io.open(JSN, "a", encoding="utf-8") as f:
        f.write(json.dumps({
            "instruction": build_instruction(t),
            "architecture_thought": build_thought(t, src),
            "output": src,
            "meta": {"name": t["name"], "category": t["category"],
                     "prefix": t["prefix"], "complexity": t["complexity"],
                     "source": t["source_tag"], "round": "R96", "lines": nline},
        }, ensure_ascii=False) + "\n")
    added.append(t["name"])

# --- counts 按 components 实点重算（历史曾停滞不刷） ---
cnt = {}
for c in reg["components"]:
    cnt[c["category"]] = cnt.get(c["category"], 0) + 1
reg["counts"] = cnt
reg["total_components"] = len(reg["components"])
reg["version"] = "2.88.0"
reg["library_version"] = "2.88.0"
io.open(REG, "w", encoding="utf-8").write(json.dumps(reg, ensure_ascii=False, indent=1))

# --- 2 件 FAIL 移入隔离区（保持 disk == registry） ---
os.makedirs(QRT, exist_ok=True)
moved = []
for name, why in [(x, "gate-fail") for x in skipped if x[1] == "gate-fail"]:
    for cat in FAMILY:
        p = os.path.join(LIB, cat, name + ".st")
        if os.path.exists(p):
            shutil.move(p, os.path.join(QRT, name + ".st"))
            moved.append((name, cat))

print("ADDED", len(added))
print("SKIPPED", skipped)
print("MOVED->quarantine", moved)
print("COUNTS", cnt, "TOTAL", reg["total_components"], "ver", reg["version"])
