# -*- coding: utf-8 -*-
"""R178 登记：40 件自研件写入 registry（全 T2；T3 运行测试未执行，不伪造）。
登记前用 unit_audit.bucket_of 复核归桶，与预期桶不符即拒登记。"""
import io, json, os, sys, datetime
from collections import Counter
sys.path.insert(0, r"C:\Library\_tools")
from unit_audit import bucket_of

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")
NOW = datetime.datetime.now().astimezone().isoformat(timespec="seconds")

# (name, cat, complexity, expect_bucket, tags)
ITEMS = [
 ("FC_DL_SodaAshCausticizingEffCalc", "DL_Process", "C2", "B7", ["纯碱", "化工", "苛化", "causticizing"]),
 ("FC_DL_SodaAshDistillerWasteChk", "DL_Process", "C2", "B7", ["纯碱", "化工", "蒸氨", "ammonia-nitrogen"]),
 ("FC_DL_SodaAshLimeKilnCO2RatioCalc", "DL_Process", "C2", "B7", ["纯碱", "窑", "石灰窑", "co2"]),
 ("FC_DL_AceticAcidMethylIodideChk", "DL_Process", "C1", "B7", ["醋酸", "化工", "羰基化", "methyl-iodide"]),
 ("FC_DL_AceticAcidColumnRefluxCalc", "DL_Process", "C2", "B7", ["醋酸", "化工", "共沸", "reflux-ratio"]),
 ("FC_DL_AceticAcidPropionicChk", "DL_Process", "C1", "B7", ["醋酸", "化工", "丙酸", "permanganate"]),
 ("FC_DL_StyreneDehydroSteamRatioCalc", "DL_Process", "C2", "B7", ["苯乙烯", "石化", "脱氢", "steam-ratio"]),
 ("FC_DL_StyreneInhibitorTBCChk", "DL_Process", "C2", "B7", ["苯乙烯", "石化", "阻聚剂", "tbc"]),
 ("FC_DL_PolystyreneMeltIndexCalc", "DL_Process", "C2", "B7", ["苯乙烯", "石化", "熔融指数", "melt-index"]),
 ("FC_DL_H2O2AnthraquinoneSolChk", "DL_Process", "C2", "B7", ["双氧水", "化工", "蒽醌", "hydrogenation-efficiency"]),
 ("FC_DL_H2O2ExtractionPurityCalc", "DL_Process", "C3", "B7", ["双氧水", "化工", "萃取", "extraction-efficiency"]),
 ("FC_DL_H2O2StabilizerDoseCalc", "DL_Process", "C2", "B7", ["双氧水", "加药", "稳定剂", "dosing"]),
 ("FC_DL_HClSynthesisClH2RatioChk", "DL_Process", "C2", "B7", ["盐酸", "化工", "氯氢", "mole-ratio"]),
 ("FC_DL_HClAbsorptionStrengthCalc", "DL_Process", "C3", "B7", ["盐酸", "化工", "吸收", "absorption"]),
 ("FC_DL_H2StationCascadePressChk", "DL_Process", "C3", "B7", ["加氢", "氢能", "级联", "cascade"]),
 ("FC_DL_H2StationPrecoolDewChk", "DL_Process", "C2", "B7", ["加氢", "氢能", "预冷", "dew-point"]),
 ("FC_DL_H2StationLeakRateCalc", "DL_Process", "C1", "B7", ["加氢", "氢能", "泄漏率", "leak-rate"]),
 ("FC_DL_CementPreheaterCycloneChk", "DL_Process", "C2", "B7", ["水泥", "窑", "预热器", "cyclone"]),
 ("FC_DL_CementAlkaliBypassRatioCalc", "DL_Process", "C3", "B7", ["水泥", "窑", "旁路放风", "alkali-bypass"]),
 ("FC_DL_HemoDialysisCondChk", "DL_Process", "C2", "B7", ["透析", "医疗", "电导率", "conductivity"]),
 ("FC_DL_HemoDialysisUfRateCalc", "DL_Process", "C1", "B7", ["透析", "医疗", "超滤率", "ultrafiltration"]),
 ("FC_DL_HemoDialysisFlowBalanceChk", "DL_Process", "C2", "B7", ["透析", "医疗", "流量比", "flow-balance"]),
 ("FC_DL_ForgingBilletTempWindowChk", "DL_Process", "C2", "B7", ["锻造", "锻造温度", "soak-time"]),
 ("FC_DL_ForgingDieWearLifeCalc", "DL_Process", "C3", "B7", ["锻造", "模具磨损", "die-life"]),
 ("FC_DL_ForgingPressLoadUtilCalc", "DL_Process", "C2", "B7", ["锻造", "压机载荷", "eccentric-load"]),
 ("FC_DL_LaserCutKerfWidthCalc", "DL_Process", "C3", "B7", ["激光", "切割", "切缝", "kerf"]),
 ("FC_DL_LaserWeldHeatInputCalc", "DL_Process", "C1", "B7", ["激光", "焊接", "热输入", "heat-input"]),
 ("FC_DL_LaserFocusOffsetChk", "DL_Process", "C1", "B7", ["激光", "焦点", "focus-offset"]),
 ("FC_DL_SAEJ1939TransportProtoChk", "DL_Comm", "C2", "B4", ["j1939", "transport-protocol", "frame"]),
 ("FC_DL_IEC61850GooseHeaderChk", "DL_Comm", "C3", "B4", ["61850", "goose", "frame", "stnum"]),
 ("FC_DL_IEC61850SvSmpSyncChk", "DL_Comm", "C2", "B4", ["61850", "sampled-value", "frame", "smp-synch"]),
 ("FC_DL_CANopenSdoAbortFrameChk", "DL_Comm", "C3", "B4", ["canopen", "sdo", "frame", "abort-code"]),
 ("FC_DL_EtherCATSoEErrorFrameChk", "DL_Comm", "C2", "B4", ["ethercat", "soe", "frame", "error-class"]),
 ("FC_DL_ProfibusDPSlaveFrameLenChk", "DL_Comm", "C3", "B4", ["profibus", "dp", "frame", "ext-diag"]),
 ("FC_DL_ModbusRtuFrameGapChk", "DL_Comm", "C2", "B4", ["modbus", "rtu", "frame", "inter-frame-gap"]),
 ("FC_DL_DiagCusumDriftChk", "DL_Diag", "C2", "B5", ["诊断", "cusum", "drift", "spc"]),
 ("FC_DL_DiagEwmaControlChk", "DL_Diag", "C2", "B5", ["诊断", "ewma", "control-chart", "spc"]),
 ("FC_DL_DiagGrubbsOutlierChk", "DL_Diag", "C4", "B5", ["诊断", "grubbs", "outlier", "statistics"]),
 ("FC_DL_DiagHampelFilterChk", "DL_Diag", "C5", "B5", ["诊断", "hampel", "median-filter", "mad"]),
 ("FC_DL_DiagSensorDriftDualChk", "DL_Diag", "C2", "B5", ["诊断", "sensor-drift", "redundancy", "comparison"]),
]

d = json.load(io.open(REG, encoding="utf-8"))
comps = d["components"]
have = {c["name"] for c in comps if isinstance(c, dict)}
added = 0
buckets = Counter()
cx_count = Counter()

for n, cat, cx, exp, tags in ITEMS:
    if n in have:
        print("SKIP 已存在", n)
        continue
    fp = os.path.join(LIB, cat, n + ".st")
    if not os.path.exists(fp):
        print("SKIP 缺文件", n)
        continue
    bk = bucket_of({"category": cat, "name": n, "function_tags": tags})
    if bk != exp:
        print("REJECT 归桶不符 %s exp=%s got=%s" % (n, exp, bk))
        continue
    key = n.split("_")[-1]
    lines = len(io.open(fp, encoding="utf-8", errors="ignore").read().splitlines())
    comps.append({
        "name": n, "category": cat,
        "type": "FB" if n.startswith("FB_") else "FC",
        "file_path": fp,
        "function_tags": tags,
        "complexity": cx, "lines": lines, "l2_status": "l2-pass",
        "registered_at": NOW,
        "origin": {"mode": "self-authored-cleanroom",
                   "source": "道莅自研 clean-room（零覆盖行业域 / 协议帧层 / 诊断算法，零代码复制）",
                   "license": "MIT", "ref_tag": "R178-MIXED"},
        "round": "R178-MIXED",
        "description": "零覆盖域自研件：%s（按公开原理与行业惯例独立实现，数值已脚本回代）" % key,
        "_key": key.upper(), "_t": "T2",
    })
    added += 1
    buckets[bk] += 1
    cx_count[cx] += 1

d["total_components"] = len(comps)
d["counts"] = dict(Counter(x["category"] for x in comps if isinstance(x, dict)))
d["last_updated"] = NOW
io.open(REG, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))
print("登记 %d 件，registry %d，桶 %s，复杂度 %s"
      % (added, len(comps), dict(buckets), dict(cx_count)))
