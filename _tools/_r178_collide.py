# -*- coding: utf-8 -*-
"""R178 撞名爆搜 + 归桶预演（禁止 ls|grep，全 os.listdir 扫）。"""
import io, json, os, sys
sys.path.insert(0, r"C:\Library\_tools")
from _r178_names import ITEMS

LIB = r"C:\Library"

# ---- 1. 全库文件名与 registry 名 ----
disk_names = {}   # lower basename -> path
disk_blob = []    # (path, lower content) 用于语义子串爆搜（只 load 前 4000 字符）
for d in os.listdir(LIB):
    p = os.path.join(LIB, d)
    if not (d.startswith("DL_") and os.path.isdir(p)):
        continue
    for f in os.listdir(p):
        if f.endswith(".st"):
            disk_names[f.lower()] = os.path.join(p, f)

reg = json.load(io.open(os.path.join(LIB, "INDEX_REGISTRY.json"), encoding="utf-8"))
reg_names = set(c["name"].lower() for c in reg["components"])
print("磁盘 .st", len(disk_names), "｜ registry 名", len(reg_names))

# ---- 2. 撞名 ----
clash = []
for nm, sub, tags in ITEMS:
    low = nm.lower()
    if low in disk_names or low in reg_names:
        clash.append(nm)
print("撞名", len(clash), clash)

# ---- 3. 前缀去 DL_ 后的子串爆搜（本次件名都较长，查关键片段是否已被占用）----
# 关键词片段：取名字中段的特征词，防止 "同名不同前缀" 的语义重复
frag_hits = []
KEYS = {
    "SodaAshBrineSatCalc": "盐水饱和",
    "SodaAshDistillerWasteChk": "蒸氨废液",
    "SodaAshLimeKilnCO2RatioCalc": "石灰窑CO2",
    "AceticAcidMethylIodideChk": "碘甲烷",
    "AceticAcidColumnRefluxCalc": "共沸回流",
    "AceticAcidPropionicChk": "丙酸杂质",
    "StyreneDehydroSteamRatioCalc": "脱氢水蒸气比",
    "StyreneInhibitorTBCChk": "TBC阻聚",
    "PolystyreneMeltIndexCalc": "熔融指数",
    "H2O2AnthraquinoneSolChk": "蒽醌工作液",
    "H2O2ExtractionPurityCalc": "萃取纯度",
    "H2O2StabilizerDoseCalc": "稳定剂加量",
    "HClSynthesisClH2RatioChk": "氯氢配比",
    "HClAbsorptionStrengthCalc": "吸收塔浓度",
    "H2StationCascadePressChk": "取气压力",
    "H2StationPrecoolDewChk": "预冷露点",
    "H2StationLeakRateCalc": "加氢泄漏率",
    "CementPreheaterCycloneChk": "预热器堵塞",
    "CementTertiaryAirTempChk": "三次风温",
    "HemoDialysisCondChk": "透析液电导",
    "HemoDialysisUfRateCalc": "超滤率",
    "HemoDialysisTmpChk": "跨膜压",
    "ForgingBilletTempWindowChk": "坯料温度窗口",
    "ForgingDieWearLifeCalc": "模具磨损寿命",
    "ForgingPressLoadUtilCalc": "压机载荷利用",
    "LaserCutKerfWidthCalc": "切缝宽度",
    "LaserWeldHeatInputCalc": "激光热输入",
    "LaserFocusOffsetChk": "焦点偏移",
    "SAEJ1939TransportProtoChk": "J1939传输",
    "IEC61850GooseHeaderChk": "GOOSE报头",
    "IEC61850SvFrameChk": "采样值帧",
    "CANopenSdoAbortCodeChk": "SDO中止",
    "EtherCATSoEErrorChk": "SoE错误",
    "ProfibusDPDiagLenChk": "DP诊断长度",
    "ModbusRtuFrameGapChk": "RTU帧间隔",
    "DiagCusumDriftChk": "累积和漂移",
    "DiagMahalanobisDistCalc": "马氏距离",
    "DiagGrubbsOutlierChk": "格拉布斯",
    "DiagHampelFilterChk": "Hampel",
    "DiagSensorDriftDualChk": "双传感器漂移",
}
for nm, sub, tags in ITEMS:
    key = nm.replace("FC_DL_", "")
    probe = KEYS.get(key, "")
    if not probe:
        continue
    hit = []
    for p in disk_names.values():
        try:
            txt = io.open(p, encoding="utf-8", errors="ignore").read()[:2500]
        except Exception:
            continue
        if probe in txt or probe.lower() in txt.lower():
            hit.append(os.path.basename(p))
    if hit:
        frag_hits.append((nm, probe, hit[:3]))
print("语义片段命中", len(frag_hits))
for h in frag_hits:
    print("  ", h[0], "<-", h[1], "->", h[2])

# ---- 4. 归桶预演 ----
import unit_audit as UA
buckets = {}
for nm, sub, tags in ITEMS:
    fake = {"name": nm, "category": sub, "function_tags": tags, "tags": tags}
    try:
        b = UA.bucket_of(fake)
    except TypeError:
        b = UA.bucket_of(nm, tags)
    buckets[nm] = b
from collections import Counter
print("归桶预演:", dict(Counter(buckets.values())))
for nm, b in buckets.items():
    print("   %-34s %s" % (nm, b))

json.dump({"clash": clash, "frag": [list(h) for h in frag_hits], "buckets": buckets},
          io.open(os.path.join(LIB, "_Staging_Raw", "2026-12-12", "r178_collide.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
