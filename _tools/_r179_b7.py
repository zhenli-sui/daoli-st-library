# -*- coding: utf-8 -*-
"""R179 批七：AUTHOR 补 5 件（撞名闸内建，撞则跳过不写）。"""
import sys, json, io, re
sys.path.insert(0, r"C:\Library\_tools")
from _r179_lib import S, emit

reg = json.load(io.open(r"C:\Library\INDEX_REGISTRY.json", encoding="utf-8"))["components"]
HAVE = {re.sub(r"[^a-z0-9]", "", c["name"].lower()): c["name"] for c in reg}
BLOB = " ".join((c["name"] + " " + " ".join(map(str, c.get("function_tags") or []))).lower() for c in reg)

B = []
A = B.append
C = "DL_Algo"
P = "DL_Process"

A(S("FC_DL_SteamTrapFailDiagCalc", C, "蒸汽疏水阀故障诊断",
    "对比疏水阀前后温差与排水温度：持续过冷判堵塞、持续过热判泄漏（直通）。",
    "rTempUp_C,REAL;rTempDown_C,REAL;rCondTemp_C,REAL;rSatTemp_C,REAL;rDtThresh_K,REAL",
    "iFault,INT;rSubcool_K,REAL;rSuperheat_K,REAL;bOk,BOOL",
    "fSub,REAL;fSup,REAL",
    """    iFault := 0;                                  // 0 正常 1 堵塞 2 泄漏
    rSubcool_K := 0.0;
    rSuperheat_K := 0.0;
    bOk := FALSE;
    IF rSatTemp_C <= 0.0 THEN
        bOk := FALSE;                             // 饱和温度缺失：无法判过冷/过热
        RETURN;
    END_IF;
    IF rDtThresh_K <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    IF (rTempUp_C < -20.0) OR (rTempUp_C > 400.0) OR (rTempDown_C < -20.0) OR (rTempDown_C > 400.0) THEN
        bOk := FALSE;                             // 温度越界：探头故障
        RETURN;
    END_IF;
    fSub := rSatTemp_C - rCondTemp_C;             // 排水过冷度
    fSup := rTempDown_C - rSatTemp_C;             // 下游过热
    rSubcool_K := fSub;
    rSuperheat_K := fSup;
    IF fSub > rDtThresh_K THEN
        iFault := 1;                              // 过冷：疏水阀堵塞（冷凝水积在阀前）
    ELSIF fSup > rDtThresh_K THEN
        iFault := 2;                              // 过热：阀芯泄漏，蒸汽直通
    END_IF;
    bOk := TRUE;""",
    origin="original-author", sid="AU-TRAP-18",
    boundary=["返回故障码而非布尔：堵塞与泄漏的处理方式完全相反，不能合并成「故障」",
              "过冷与过热同时满足时优先判堵塞（堵塞是更危险的一种）"]))

A(S("FC_DL_PumpNpshMarginChk", P, "泵汽蚀余量校核",
    "NPSHa = (p_s - p_v)/(ρg) + h_s；裕度 = NPSHa - NPSHr，须 ≥0.5 m。",
    "rSuctPress_bar,REAL;rVapPress_bar,REAL;rDensity_kpm3,REAL;rStaticHead_m,REAL;rNpshr_m,REAL",
    "rNpsha_m,REAL;rMargin_m,REAL;bCavitation,BOOL;bOk,BOOL",
    "fPress,REAL;fNpsha,REAL",
    """    rNpsha_m := 0.0;
    rMargin_m := 0.0;
    bCavitation := FALSE;
    bOk := FALSE;
    IF (rDensity_kpm3 <= 0.0) OR (rDensity_kpm3 > 2000.0) THEN
        bOk := FALSE;                             // 密度越界
        RETURN;
    END_IF;
    IF rNpshr_m <= 0.0 THEN
        bOk := FALSE;                             // 必需汽蚀余量缺失（泵样本值）
        RETURN;
    END_IF;
    fPress := (rSuctPress_bar - rVapPress_bar) * 100000.0 / (rDensity_kpm3 * 9.81);   // 压头 m
    fNpsha := fPress + rStaticHead_m;              // 有效汽蚀余量
    rNpsha_m := fNpsha;
    rMargin_m := fNpsha - rNpshr_m;
    bCavitation := rMargin_m < 0.5;               // 工程最小裕度 0.5 m
    bOk := TRUE;""",
    origin="original-author", sid="AU-NPSH-19",
    accept=["吸入 1.0 bar、汽化 0.023 bar、ρ=998、静压头 2.0、NPSHr 3.0 → NPSHa≈11.99 m，不汽蚀：1.0-0.023=0.977bar→9.98m+2=11.98m，裕度 8.98m"],
    boundary=["最小裕度取 0.5 m（工程惯例）；高温或易汽化介质应由上层调大",
              "汽化压力必须由介质温度查表给出，本函数不做温度→压力换算以避免内嵌物性表"]))

A(S("FC_DL_CompressorSurgeMarginCalc", P, "离心压缩机喘振裕度",
    "裕度 = (Q_现/Q_喘振 - 1)×100%；低于 10% 须开防喘振阀。",
    "rFlowNow_m3h,REAL;rFlowSurge_m3h,REAL;rPressRatio,REAL;rMarginMin_pct,REAL",
    "rMargin_pct,REAL;bOpenAntiSurge,BOOL;bOk,BOOL",
    "fM,REAL",
    """    rMargin_pct := 0.0;
    bOpenAntiSurge := FALSE;
    bOk := FALSE;
    IF rFlowSurge_m3h <= 0.0 THEN
        bOk := FALSE;                             // 喘振流量缺失（性能曲线未录入）
        RETURN;
    END_IF;
    IF (rFlowNow_m3h < 0.0) OR (rFlowNow_m3h > 1.0E6) THEN
        bOk := FALSE;                             // 流量越界
        RETURN;
    END_IF;
    IF rMarginMin_pct <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    fM := 100.0 * (rFlowNow_m3h / rFlowSurge_m3h - 1.0);   // 相对喘振点的流量裕度
    rMargin_pct := fM;
    bOpenAntiSurge := fM < rMarginMin_pct;         // 裕度不足即开阀
    bOk := TRUE;""",
    origin="original-author", sid="AU-SURGE-20",
    boundary=["裕度按流量比计算，不含压比修正；变转速工况须由上层按性能曲线插值喘振流量",
              "裕度为负表示已在喘振区，仍返回负值不钳零，供趋势分析识别真实越界深度"]))

A(S("FC_DL_EjectorStageVacuumCalc", P, "蒸汽喷射器级数需求计算",
    "按压缩比逐级校核：单级最大压比约 5~6，总压比 = (P1/Pn)^(1/n)。",
    "rSuction_mbar,REAL;rDischarge_mbar,REAL;rRatioPerStage,REAL",
    "iStages,INT;rTotalRatio,REAL;bOk,BOOL",
    "fRatio,REAL;iN,INT;fStage,REAL",
    """    iStages := 0;
    rTotalRatio := 0.0;
    bOk := FALSE;
    IF (rSuction_mbar <= 0.0) OR (rDischarge_mbar <= 0.0) THEN
        bOk := FALSE;                             // 压力必须为绝压且 >0
        RETURN;
    END_IF;
    IF rDischarge_mbar < rSuction_mbar THEN
        bOk := FALSE;                             // 排出低于吸入：不是压缩工况
        RETURN;
    END_IF;
    IF (rRatioPerStage <= 1.0) OR (rRatioPerStage > 10.0) THEN
        bOk := FALSE;                             // 单级压比越界（工程 4~6）
        RETURN;
    END_IF;
    fRatio := rDischarge_mbar / rSuction_mbar;
    rTotalRatio := fRatio;
    iN := 0;
    fStage := 1.0;
    WHILE fStage < fRatio DO
        fStage := fStage * rRatioPerStage;        // 逐级相乘
        iN := iN + 1;
        IF iN > 10 THEN
            EXIT;                                 // 保护：最多 10 级
        END_IF;
    END_WHILE;
    iStages := iN;
    bOk := TRUE;""",
    origin="original-author", sid="AU-EJEC-21",
    accept=["吸入 50 mbar、排出 1000 mbar、单级 5 → 总压比 20、需 2 级"]))

A(S("FC_DL_CrystallizerSupersatCalc", P, "结晶器过饱和度计算",
    "S = C/C*；1.05~1.20 为介稳区（长晶不结垢），超 1.3 爆发成核。",
    "rConc_kgm3,REAL;rSatConc_kgm3,REAL;rTemp_C,REAL;rSCrit,REAL",
    "rS,REAL;bMetastable,BOOL;bNucleation,BOOL;bOk,BOOL",
    "fS,REAL",
    """    rS := 0.0;
    bMetastable := FALSE;
    bNucleation := FALSE;
    bOk := FALSE;
    IF rSatConc_kgm3 <= 0.0 THEN
        bOk := FALSE;                             // 饱和浓度缺失（须由温度查溶解度曲线）
        RETURN;
    END_IF;
    IF rConc_kgm3 < 0.0 THEN
        bOk := FALSE;                             // 浓度为负
        RETURN;
    END_IF;
    IF (rSCrit < 1.0) OR (rSCrit > 3.0) THEN
        bOk := FALSE;                             // 临界过饱和度越界
        RETURN;
    END_IF;
    fS := rConc_kgm3 / rSatConc_kgm3;             // 过饱和度
    rS := fS;
    bMetastable := (fS >= 1.05) AND (fS <= 1.20); // 介稳区
    bNucleation := fS > rSCrit;                   // 爆发成核
    bOk := TRUE;""",
    origin="original-author", sid="AU-CRYST-22",
    accept=["浓度 380、饱和 340、临界 1.30 → S=1.118，处介稳区"]))


if __name__ == "__main__":
    n = 0
    for i, it in enumerate(B, 1):
        k = re.sub(r"[^a-z0-9]", "", it["name"].lower())
        if k in HAVE:
            print("撞名跳过:", it["name"], "已有:", HAVE[k])
            continue
        # 子串爆搜
        low = it["name"].replace("FC_DL_", "").replace("FB_DL_", "").lower()
        hits = [w for w in re.findall(r"[a-z]{5,}", low) if BLOB.count(w) > 6]
        if hits:
            print("  子串提示:", it["name"], hits)
        emit(it, "R179", i)
        n += 1
    print("batch7 落盘 %d 件" % n)
