# -*- coding: utf-8 -*-
"""R178 命名清单：40 件（已避开 6 处语义片段命中，R178-FIX1）。"""

# (name, subdir, tags)
ITEMS = [
    # ===== B7 行业 28 件 =====
    # 纯碱（Solvay 氨碱法）—— 避开既有 ChlorAlkaliBrineSaturationCalc
    ("FC_DL_SodaAshCausticizingEffCalc",  "DL_Process", ["纯碱", "苛化", "氨碱法"]),
    ("FC_DL_SodaAshDistillerWasteChk",    "DL_Process", ["纯碱", "蒸氨", "废液"]),
    ("FC_DL_SodaAshLimeKilnCO2RatioCalc", "DL_Process", ["纯碱", "石灰窑", "CO2"]),
    # 醋酸
    ("FC_DL_AceticAcidMethylIodideChk",   "DL_Process", ["醋酸", "羰基化", "碘甲烷"]),
    ("FC_DL_AceticAcidColumnRefluxCalc",  "DL_Process", ["醋酸", "共沸", "回流比"]),
    ("FC_DL_AceticAcidPropionicChk",      "DL_Process", ["醋酸", "丙酸", "杂质"]),
    # 苯乙烯 / 聚苯乙烯
    ("FC_DL_StyreneDehydroSteamRatioCalc", "DL_Process", ["苯乙烯", "脱氢", "水蒸气比"]),
    ("FC_DL_StyreneInhibitorTBCChk",      "DL_Process", ["苯乙烯", "阻聚剂", "TBC"]),
    ("FC_DL_PolystyreneMeltIndexCalc",    "DL_Process", ["聚苯乙烯", "熔融指数", "聚合"]),
    # 双氧水
    ("FC_DL_H2O2AnthraquinoneSolChk",     "DL_Process", ["双氧水", "蒽醌", "工作液"]),
    ("FC_DL_H2O2ExtractionPurityCalc",    "DL_Process", ["双氧水", "萃取", "纯度"]),
    ("FC_DL_H2O2StabilizerDoseCalc",      "DL_Process", ["双氧水", "稳定剂", "加药"]),
    # 盐酸
    ("FC_DL_HClSynthesisClH2RatioChk",    "DL_Process", ["盐酸", "氯氢", "合成配比"]),
    ("FC_DL_HClAbsorptionStrengthCalc",   "DL_Process", ["盐酸", "吸收塔", "浓度"]),
    # 加氢站
    ("FC_DL_H2StationCascadePressChk",    "DL_Process", ["加氢", "顺序控制", "取气压力"]),
    ("FC_DL_H2StationPrecoolDewChk",      "DL_Process", ["加氢", "预冷", "露点"]),
    ("FC_DL_H2StationLeakRateCalc",       "DL_Process", ["加氢", "泄漏率", "安全"]),
    # 水泥窑尾 —— 避开既有 GrateCooler / Baghouse
    ("FC_DL_CementPreheaterCycloneChk",   "DL_Process", ["水泥", "窑尾", "预热器堵塞"]),
    ("FC_DL_CementAlkaliBypassRatioCalc", "DL_Process", ["水泥", "窑尾", "旁路放风"]),
    # 血液透析 —— 避开既有 MembraneTmpCalc
    ("FC_DL_HemoDialysisCondChk",         "DL_Process", ["透析", "电导率", "透析液"]),
    ("FC_DL_HemoDialysisUfRateCalc",      "DL_Process", ["透析", "超滤率", "脱水"]),
    ("FC_DL_HemoDialysisFlowBalanceChk",  "DL_Process", ["透析", "血流量", "流量比"]),
    # 锻造
    ("FC_DL_ForgingBilletTempWindowChk",  "DL_Process", ["锻造", "坯料温度", "窗口"]),
    ("FC_DL_ForgingDieWearLifeCalc",      "DL_Process", ["锻造", "模具磨损", "寿命"]),
    ("FC_DL_ForgingPressLoadUtilCalc",    "DL_Process", ["锻造", "压机载荷", "利用率"]),
    # 激光加工
    ("FC_DL_LaserCutKerfWidthCalc",       "DL_Process", ["激光", "切缝宽度", "切割"]),
    ("FC_DL_LaserWeldHeatInputCalc",      "DL_Process", ["激光", "热输入", "焊接"]),
    ("FC_DL_LaserFocusOffsetChk",         "DL_Process", ["激光", "焦点偏移", "对焦"]),
    # ===== B4 协议 7 件（名字必须含 B4 强关键词，且避开 diag/alarm/fault）=====
    ("FC_DL_SAEJ1939TransportProtoChk",   "DL_Comm",    ["J1939", "多帧", "frame"]),
    ("FC_DL_IEC61850GooseHeaderChk",      "DL_Comm",    ["GOOSE", "报文头", "frame"]),
    ("FC_DL_IEC61850SvSmpSyncChk",        "DL_Comm",    ["SV", "采样同步", "frame"]),
    ("FC_DL_CANopenSdoAbortFrameChk",     "DL_Comm",    ["CANopen", "SDO", "frame"]),
    ("FC_DL_EtherCATSoEErrorFrameChk",    "DL_Comm",    ["EtherCAT", "SoE", "frame"]),
    ("FC_DL_ProfibusDPSlaveFrameLenChk",  "DL_Comm",    ["PROFIBUS", "从站", "frame"]),
    ("FC_DL_ModbusRtuFrameGapChk",        "DL_Comm",    ["Modbus", "RTU", "frame"]),
    # ===== B5 诊断 5 件（前缀 Diag 保证落 B5）=====
    ("FC_DL_DiagCusumDriftChk",           "DL_Diag",    ["诊断", "累积和", "漂移"]),
    ("FC_DL_DiagEwmaControlChk",          "DL_Diag",    ["诊断", "EWMA", "控制图"]),
    ("FC_DL_DiagGrubbsOutlierChk",        "DL_Diag",    ["诊断", "格拉布斯", "离群"]),
    ("FC_DL_DiagHampelFilterChk",         "DL_Diag",    ["诊断", "Hampel", "滤波"]),
    ("FC_DL_DiagSensorDriftDualChk",      "DL_Diag",    ["诊断", "双传感器", "漂移"]),
]

if __name__ == "__main__":
    from collections import Counter
    print("总件数", len(ITEMS))
    print(Counter(x[1] for x in ITEMS))
