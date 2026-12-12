# -*- coding: utf-8 -*-
"""R179 批三：虚拟场景路径（C）20 件 —— 矿山/水泥 8、水务 6、暖通 6。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
from _r179_lib import S, emit

B = []
A = B.append
P = "DL_Process"

A(S("FC_DL_BallMillCirculatingLoadCalc", P, "球磨机循环负荷计算",
    "循环负荷 = 返砂量 / 新给矿量 ×100%；与分级机返砂比、磨机通过量互为约束。",
    "rSandReturn_tph,REAL;rFreshFeed_tph,REAL;rMillPower_kW,REAL",
    "rCircLoad_pct,REAL;bHigh,BOOL;bOk,BOOL",
    "fRatio,REAL",
    """    rCircLoad_pct := 0.0;
    bHigh := FALSE;
    bOk := FALSE;
    IF rFreshFeed_tph <= 0.0 THEN
        bOk := FALSE;                             // 新给矿为零：磨机空转或给矿中断
        RETURN;
    END_IF;
    IF rSandReturn_tph < 0.0 THEN
        bOk := FALSE;                             // 返砂为负：皮带秤反向
        RETURN;
    END_IF;
    IF rMillPower_kW <= 0.0 THEN
        bOk := FALSE;                             // 磨机无功率：已停机，负荷无意义
        RETURN;
    END_IF;
    fRatio := 100.0 * rSandReturn_tph / rFreshFeed_tph;
    rCircLoad_pct := LIMIT(0.0, fRatio, 1000.0);  // 典型 200~350%
    bHigh := rCircLoad_pct > 400.0;               // 超 400% 易堵磨
    bOk := TRUE;""",
    sid="VS-MILL-21",
    accept=["返砂 240 t/h、给矿 100 t/h → 240%，bHigh=FALSE"]))

A(S("FC_DL_FlotationReagentDosageCalc", P, "浮选药剂单耗计算",
    "单耗 = 药剂流量(kg/h) / 原矿处理量(t/h)，单位 g/t；按品位折算到金属量单耗。",
    "rReagent_kgh,REAL;rFeed_tph,REAL;rGrade_pct,REAL",
    "rDosage_gt,REAL;rDosageMetal_gt,REAL;bOk,BOOL",
    "fBase,REAL",
    """    rDosage_gt := 0.0;
    rDosageMetal_gt := 0.0;
    bOk := FALSE;
    IF rFeed_tph <= 0.0 THEN
        bOk := FALSE;                             // 处理量为零：无法折算单耗
        RETURN;
    END_IF;
    IF rReagent_kgh < 0.0 THEN
        bOk := FALSE;                             // 药剂量为负：加药泵计量错
        RETURN;
    END_IF;
    fBase := 1000.0 * rReagent_kgh / rFeed_tph;   // kg/h ÷ t/h ×1000 = g/t
    rDosage_gt := fBase;
    IF (rGrade_pct <= 0.0) OR (rGrade_pct > 100.0) THEN
        rDosageMetal_gt := 0.0;                   // 品位异常不折算
        bOk := TRUE;
        RETURN;
    END_IF;
    rDosageMetal_gt := fBase / (rGrade_pct / 100.0);   // 按金属量单耗
    bOk := TRUE;""",
    sid="VS-FLT-22",
    accept=["药剂 12 kg/h、处理量 100 t/h → 120 g/t"]))

A(S("FC_DL_ThickenerUnderflowDensityCalc", P, "浓密机底流浓度控制",
    "由固体质量平衡反算底流浓度：C = Ms / (Ms/ρs + Mw/ρw)，按底流流量与浓度设定给稀释水量。",
    "rUnder_tph,REAL;rUnderSolid_pct,REAL;rSetSolid_pct,REAL",
    "rDilutionWater_m3h,REAL;rGap_pct,REAL;bOk,BOOL",
    "fMs,REAL;fWaterNow,REAL;fWaterSet,REAL",
    """    rDilutionWater_m3h := 0.0;
    rGap_pct := 0.0;
    bOk := FALSE;
    IF rUnder_tph <= 0.0 THEN
        bOk := FALSE;                             // 底流为零：泵停，不加水
        RETURN;
    END_IF;
    IF (rUnderSolid_pct <= 0.0) OR (rUnderSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 浓度越界：密度计失效
        RETURN;
    END_IF;
    IF (rSetSolid_pct <= 0.0) OR (rSetSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 设定值非法
        RETURN;
    END_IF;
    fMs := rUnder_tph * rUnderSolid_pct / 100.0;  // 固体质量流 t/h
    fWaterNow := rUnder_tph - fMs;                // 当前水质量流 t/h
    fWaterSet := fMs * (100.0 - rSetSolid_pct) / rSetSolid_pct;   // 目标水量
    rDilutionWater_m3h := fWaterSet - fWaterNow;  // 正＝需加水，负＝需浓缩
    rGap_pct := rUnderSolid_pct - rSetSolid_pct;
    bOk := TRUE;""",
    sid="VS-THK-23",
    boundary=["返回值为「需增减水量」，负值代表应减少水量（不能钳到 0，否则永远加不上去也降不下来）"],
    accept=["底流 100 t/h、浓度 60%、目标 68% → Ms=60、现水 40、目标水 28.2、需减 11.8 m3/h"]))

A(S("FC_DL_TailingsBeachLengthChk", P, "尾矿库干滩长度判定",
    "干滩长度 = (库水位到堆积坝顶水平距离)；低于设计最小干滩长度即进入警戒。",
    "rWaterLevel_m,REAL;rDamCrest_m,REAL;rSlope,REAL;rMinBeach_m,REAL",
    "rBeach_m,REAL;bAlarm,BOOL;bOk,BOOL",
    "fDrop,REAL;fBeach,REAL",
    """    rBeach_m := 0.0;
    bAlarm := FALSE;
    bOk := FALSE;
    IF rMinBeach_m <= 0.0 THEN
        bOk := FALSE;                             // 设计值缺失：不能判警戒
        RETURN;
    END_IF;
    IF rSlope <= 0.0 THEN
        bOk := FALSE;                             // 滩面坡度缺失
        RETURN;
    END_IF;
    fDrop := rDamCrest_m - rWaterLevel_m;         // 高差 m
    IF fDrop < 0.0 THEN
        bOk := FALSE;                             // 水位高于坝顶：漫顶风险，交专项逻辑
        RETURN;
    END_IF;
    fBeach := fDrop / rSlope;                     // 水平干滩长度 m
    rBeach_m := fBeach;
    bAlarm := fBeach < rMinBeach_m;               // 低于设计最小干滩
    bOk := TRUE;""",
    sid="VS-TSF-24",
    accept=["坝顶 120 m、水位 114 m、坡 0.02、最小 200 m → 干滩 300 m，不报警"]))

A(S("FC_DL_VrmSeparatorSpeedCalc", P, "生料立磨选粉机转速设定",
    "选粉机转速与成品细度近似反比：n = n0 · (R0/R)^0.5，R 为 80 μm 筛余。",
    "rTargetR_pct,REAL;rBaseR_pct,REAL;rBaseSpeed_rpm,REAL;rSpeedMax_rpm,REAL",
    "rSpeed_rpm,REAL;bSat,BOOL;bOk,BOOL",
    "fN,REAL",
    """    rSpeed_rpm := 0.0;
    bSat := FALSE;
    bOk := FALSE;
    IF (rTargetR_pct <= 0.0) OR (rTargetR_pct > 50.0) THEN
        bOk := FALSE;                             // 目标筛余越界（生料常 12~18%）
        RETURN;
    END_IF;
    IF (rBaseR_pct <= 0.0) OR (rBaseSpeed_rpm <= 0.0) THEN
        bOk := FALSE;                             // 基准点缺失：无标定曲线不能反推
        RETURN;
    END_IF;
    IF rSpeedMax_rpm <= 0.0 THEN
        bOk := FALSE;                             // 上限缺失
        RETURN;
    END_IF;
    fN := rBaseSpeed_rpm * SQRT(rBaseR_pct / rTargetR_pct);   // 近似反比标定
    IF fN > rSpeedMax_rpm THEN
        rSpeed_rpm := rSpeedMax_rpm;              // 到顶
        bSat := TRUE;                             // 已达上限，细度无法再提高
        bOk := TRUE;
        RETURN;
    END_IF;
    rSpeed_rpm := fN;
    bSat := FALSE;
    bOk := TRUE;""",
    sid="VS-VRM-25",
    accept=["基准 15%@900 rpm、目标 12% → 1006 rpm"]))

A(S("FC_DL_ClinkerCoolerAirCalc", P, "篦冷机冷却风量计算",
    "按熟料热平衡：Q = m·cp·ΔT，风量 = Q/(ρ·cp_air·ΔT_air)，含 10% 漏风裕度。",
    "rClinker_tph,REAL;rClinkerIn_C,REAL;rClinkerOut_C,REAL;rAirIn_C,REAL;rAirOut_C,REAL",
    "rAir_Nm3h,REAL;bOk,BOOL",
    "fQ_kW,REAL;fDT,REAL;fV,REAL",
    """    rAir_Nm3h := 0.0;
    bOk := FALSE;
    IF rClinker_tph <= 0.0 THEN
        bOk := FALSE;                             // 无熟料：无需冷却风
        RETURN;
    END_IF;
    IF rClinkerIn_C <= rClinkerOut_C THEN
        bOk := FALSE;                             // 出口不低于入口：测温接反
        RETURN;
    END_IF;
    IF rAirOut_C <= rAirIn_C THEN
        bOk := FALSE;                             // 风侧无温升：风量计或测温失效
        RETURN;
    END_IF;
    (* 熟料比热 0.92 kJ/(kg·K)，空气 1.005 kJ/(kg·K)，空气密度 1.293 kg/Nm3 *)
    fQ_kW := rClinker_tph * 1000.0 / 3600.0 * 0.92 * (rClinkerIn_C - rClinkerOut_C);
    fDT := rAirOut_C - rAirIn_C;
    fV := fQ_kW / (1.293 * 1.005 * fDT) * 3600.0;     // Nm3/h
    rAir_Nm3h := LIMIT(0.0, fV * 1.1, 1.0E6);     // 含 10% 漏风裕度
    bOk := TRUE;""",
    sid="VS-CLR-26",
    accept=["熟料 250 t/h、1350→100 ℃、风 30→250 ℃ → Q=79.7 MW、风量约 1.04e6 Nm3/h×1.1"]))

A(S("FC_DL_SiloGrainTempRiseChk", P, "粮仓粮堆温升速率判定",
    "按小时温升速率判发热：ΔT/Δt > 0.5 K/h 即局部发热，需通风或倒仓。",
    "rTempNow_C,REAL;rTempPrev_C,REAL;rDt_h,REAL;rAmbient_C,REAL",
    "rRate_Kh,REAL;bFever,BOOL;bOk,BOOL",
    "fRate,REAL",
    """    rRate_Kh := 0.0;
    bFever := FALSE;
    bOk := FALSE;
    IF rDt_h <= 0.0 THEN
        bOk := FALSE;                             // 时间间隔为零：不能算速率
        RETURN;
    END_IF;
    IF rDt_h > 24.0 THEN
        bOk := FALSE;                             // 间隔过长（>24 h）：平均值掩盖发热
        RETURN;
    END_IF;
    IF (rTempNow_C < -30.0) OR (rTempNow_C > 80.0) THEN
        bOk := FALSE;                             // 测温电缆断线/短路
        RETURN;
    END_IF;
    fRate := (rTempNow_C - rTempPrev_C) / rDt_h;  // K/h
    rRate_Kh := fRate;
    bFever := fRate > 0.5;                        // 0.5 K/h 为行业警戒线
    bOk := TRUE;""",
    sid="VS-SILO-27",
    accept=["从 22 ℃ 到 24 ℃ 用时 3 h → 0.667 K/h，bFever=TRUE"]))

A(S("FC_DL_PumpStationOptimalSpeedCalc", P, "泵站调速节能最优转速",
    "按相似定律 P ∝ n^3、H ∝ n^2：目标流量下所需转速 n = n0·(Q/Q0)，功率按三次方折算。",
    "rFlowSet_m3h,REAL;rFlowBase_m3h,REAL;rSpeedBase_rpm,REAL;rPowerBase_kW,REAL;rSpeedMin_rpm,REAL",
    "rSpeed_rpm,REAL;rPowerEst_kW,REAL;bBelowMin,BOOL;bOk,BOOL",
    "fN,REAL;fK",
    """    rSpeed_rpm := 0.0;
    rPowerEst_kW := 0.0;
    bBelowMin := FALSE;
    bOk := FALSE;
    IF (rFlowBase_m3h <= 0.0) OR (rSpeedBase_rpm <= 0.0) THEN
        bOk := FALSE;                             // 基准点缺失
        RETURN;
    END_IF;
    IF rFlowSet_m3h <= 0.0 THEN
        bOk := FALSE;                             // 目标流量为零：应停机而非降速
        RETURN;
    END_IF;
    IF rSpeedMin_rpm <= 0.0 THEN
        bOk := FALSE;                             // 最低转速缺失
        RETURN;
    END_IF;
    fK := rFlowSet_m3h / rFlowBase_m3h;           // 流量比
    fN := rSpeedBase_rpm * fK;                    // 相似定律：Q ∝ n
    IF fN < rSpeedMin_rpm THEN
        rSpeed_rpm := rSpeedMin_rpm;              // 触底
        bBelowMin := TRUE;                        // 需改用台数切换或切削叶轮
    ELSE
        rSpeed_rpm := fN;
    END_IF;
    rPowerEst_kW := rPowerBase_kW * fK * fK * fK; // P ∝ n^3
    bOk := TRUE;""",
    sid="VS-PMP-28",
    accept=["基准 1000 m3/h@1450 rpm@110 kW、目标 800 → 1160 rpm、56.3 kW"]))

A(S("FC_DL_CoagulantDoseJarTestCalc", P, "混凝剂投加量烧杯试验换算",
    "由烧杯试验最优投加量换算到生产：D = D_jar · (C_p/C_j)^k，浊度修正指数 k 常见 0.5~0.8。",
    "rDoseJar_mgL,REAL;rTurbJar_NTU,REAL;rTurbNow_NTU,REAL;rExpK,REAL;rFlow_m3h,REAL",
    "rDose_mgL,REAL;rFeed_kgh,REAL;bOk,BOOL",
    "fRatio,REAL;fD",
    """    rDose_mgL := 0.0;
    rFeed_kgh := 0.0;
    bOk := FALSE;
    IF (rDoseJar_mgL <= 0.0) OR (rTurbJar_NTU <= 0.0) THEN
        bOk := FALSE;                             // 烧杯试验数据缺失
        RETURN;
    END_IF;
    IF rTurbNow_NTU <= 0.0 THEN
        bOk := FALSE;                             // 现浊度为零：浊度仪故障
        RETURN;
    END_IF;
    IF (rExpK <= 0.0) OR (rExpK > 1.5) THEN
        bOk := FALSE;                             // 指数越界
        RETURN;
    END_IF;
    fRatio := rTurbNow_NTU / rTurbJar_NTU;        // 浊度比
    fD := rDoseJar_mgL * EXPT(fRatio, rExpK);     // 幂律外推
    rDose_mgL := LIMIT(0.0, fD, 200.0);           // 上限 200 mg/L，超出应换药剂
    IF rFlow_m3h > 0.0 THEN
        rFeed_kgh := rDose_mgL * rFlow_m3h / 1000.0;   // mg/L × m3/h ÷1000 = kg/h
        bOk := TRUE;
    ELSE
        bOk := FALSE;                             // 流量为零：只给浓度不给投加量
    END_IF;""",
    sid="VS-COAG-29",
    accept=["烧杯 20 mg/L@10 NTU、现 40 NTU、k=0.6 → 30.3 mg/L；流量 500 → 15.2 kg/h"]))

A(S("FC_DL_FilterBackwashIntensityCalc", P, "滤池反冲洗强度与历时校核",
    "强度 q = Q/(A·t)；气水联合冲洗需 q_air 与 q_water 分列，且膨胀率 15~25%。",
    "rWater_m3,REAL;rArea_m2,REAL;rDuration_min,REAL;rAir_m3,REAL",
    "rQwater_Lsm2,REAL;rQair_Lsm2,REAL;bOk,BOOL",
    "fQw,REAL;fQa",
    """    rQwater_Lsm2 := 0.0;
    rQair_Lsm2 := 0.0;
    bOk := FALSE;
    IF (rArea_m2 <= 0.0) OR (rDuration_min <= 0.0) THEN
        bOk := FALSE;                             // 面积或历时缺失
        RETURN;
    END_IF;
    IF (rWater_m3 <= 0.0) OR (rWater_m3 > 5000.0) THEN
        bOk := FALSE;                             // 水量越界
        RETURN;
    END_IF;
    fQw := rWater_m3 * 1000.0 / rArea_m2 / (rDuration_min * 60.0);   // L/(s·m2)
    rQwater_Lsm2 := fQw;
    IF rAir_m3 > 0.0 THEN
        fQa := rAir_m3 * 1000.0 / rArea_m2 / (rDuration_min * 60.0);
        rQair_Lsm2 := fQa;
    ELSE
        rQair_Lsm2 := 0.0;                        // 单水冲，无气冲
    END_IF;
    bOk := TRUE;""",
    sid="VS-FILT-30",
    accept=["水量 600 m3、面积 100 m2、历时 8 min → 12.5 L/(s·m2)，在 12~15 区间内"]))

A(S("FC_DL_SludgeCakeMoistureCalc", P, "污泥脱水泥饼含水率核算",
    "含水率 = 1 - 干固体量/泥饼量；由进泥量与干固体回收率反算，用于评价脱水性能。",
    "rFeed_m3h,REAL;rFeedSolid_pct,REAL;rCake_tph,REAL;rRecovery_pct,REAL",
    "rCakeMoist_pct,REAL;rSolidLoad_kgh,REAL;bOk,BOOL",
    "fDs,REAL",
    """    rCakeMoist_pct := 0.0;
    rSolidLoad_kgh := 0.0;
    bOk := FALSE;
    IF (rFeed_m3h <= 0.0) OR (rCake_tph <= 0.0) THEN
        bOk := FALSE;                             // 进泥或泥饼为零：脱水机未运行
        RETURN;
    END_IF;
    IF (rFeedSolid_pct <= 0.0) OR (rFeedSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 含固率越界
        RETURN;
    END_IF;
    IF (rRecovery_pct <= 0.0) OR (rRecovery_pct > 100.0) THEN
        bOk := FALSE;                             // 回收率越界
        RETURN;
    END_IF;
    fDs := rFeed_m3h * 1000.0 * rFeedSolid_pct / 100.0 * rRecovery_pct / 100.0;   // kg/h 干固体
    rSolidLoad_kgh := fDs;
    rCakeMoist_pct := LIMIT(0.0, 100.0 * (1.0 - (fDs / 1000.0) / rCake_tph), 100.0);   // 含水率 %
    bOk := TRUE;""",
    sid="VS-SLUD-31",
    accept=["进泥 50 m3/h、含固 3%、泥饼 2.2 t/h、回收 95% → 干固体 1425 kg/h、含水率 35.2%"]))

A(S("FC_DL_PipeHazenWilliamsCalc", P, "管网海曾-威廉摩阻计算",
    "h = 10.67·L·Q^1.852 / (C^1.852·D^4.87)，Q 为 m3/s，D 为 m。",
    "rFlow_m3h,REAL;rLength_m,REAL;rDia_m,REAL;rC,REAL",
    "rHeadloss_m,REAL;rVelocity_ms,REAL;bOk,BOOL",
    "fQ,REAL;fH",
    """    rHeadloss_m := 0.0;
    rVelocity_ms := 0.0;
    bOk := FALSE;
    IF (rDia_m <= 0.0) OR (rLength_m <= 0.0) THEN
        bOk := FALSE;                             // 几何缺失
        RETURN;
    END_IF;
    IF (rC < 60.0) OR (rC > 160.0) THEN
        bOk := FALSE;                             // 粗糙系数越界（管材不可能）
        RETURN;
    END_IF;
    IF rFlow_m3h <= 0.0 THEN
        rHeadloss_m := 0.0;                       // 零流量零损失
        rVelocity_ms := 0.0;
        bOk := TRUE;
        RETURN;
    END_IF;
    fQ := rFlow_m3h / 3600.0;                     // m3/s
    fH := 10.67 * rLength_m * EXPT(fQ, 1.852) / (EXPT(rC, 1.852) * EXPT(rDia_m, 4.87));
    rHeadloss_m := fH;
    rVelocity_ms := fQ / (3.14159265 * rDia_m * rDia_m / 4.0);
    bOk := TRUE;""",
    sid="VS-PIPE-32",
    accept=["Q=360 m3/h、L=1000 m、DN300、C=130 → v=1.415 m/s、h≈4.36 m"]))

A(S("FC_DL_ChlorineDecayCalc", P, "管网余氯衰减计算",
    "一级衰减 C = C0·exp(-k·t)；k 随温度与管材变化，25 ℃ PVC 约 0.05 /h。",
    "rC0_mgL,REAL;rK_perh,REAL;rResidTime_h,REAL;rTemp_C,REAL",
    "rC_mgL,REAL;bBelowMin,BOOL;bOk,BOOL",
    "fC,REAL;fKt",
    """    rC_mgL := 0.0;
    bBelowMin := FALSE;
    bOk := FALSE;
    IF (rC0_mgL <= 0.0) OR (rC0_mgL > 5.0) THEN
        bOk := FALSE;                             // 出厂余氯越界
        RETURN;
    END_IF;
    IF (rK_perh < 0.0) OR (rK_perh > 2.0) THEN
        bOk := FALSE;                             // 衰减系数越界
        RETURN;
    END_IF;
    IF (rResidTime_h < 0.0) OR (rResidTime_h > 240.0) THEN
        bOk := FALSE;                             // 停留时间越界（>10 天不合理）
        RETURN;
    END_IF;
    (* 温度修正：每升 10 ℃ 衰减系数约增 1.6 倍（Arrhenius 近似） *)
    fKt := rK_perh * EXPT(1.6, (rTemp_C - 20.0) / 10.0);
    fC := rC0_mgL * EXP(-fKt * rResidTime_h);
    rC_mgL := LIMIT(0.0, fC, 5.0);
    bBelowMin := rC_mgL < 0.05;                   // 低于 0.05 mg/L 失去持续消毒能力
    bOk := TRUE;""",
    sid="VS-CL2-33",
    accept=["C0=0.8、k=0.05、t=12 h、20 ℃ → 0.44 mg/L"]))

A(S("FC_DL_MembraneFluxTmpChk", P, "膜通量与跨膜压差判定",
    "通量 J = Q/A（L/(m2·h)）；比通量 = J/TMP；比通量下降 15% 即判污堵。",
    "rPermeate_m3h,REAL;rArea_m2,REAL;rTmp_bar,REAL;rFluxBase_Lmh,REAL",
    "rFlux_Lmh,REAL;rSpecFlux,REAL;rDrop_pct,REAL;bFoul,BOOL;bOk,BOOL",
    "fJ,REAL",
    """    rFlux_Lmh := 0.0;
    rSpecFlux := 0.0;
    rDrop_pct := 0.0;
    bFoul := FALSE;
    bOk := FALSE;
    IF (rArea_m2 <= 0.0) THEN
        bOk := FALSE;                             // 膜面积缺失
        RETURN;
    END_IF;
    IF (rTmp_bar <= 0.0) OR (rTmp_bar > 10.0) THEN
        bOk := FALSE;                             // 跨膜压差越界
        RETURN;
    END_IF;
    fJ := rPermeate_m3h * 1000.0 / rArea_m2;      // L/(m2·h)
    rFlux_Lmh := fJ;
    rSpecFlux := fJ / rTmp_bar;                   // LMH/bar
    IF rFluxBase_Lmh > 0.0 THEN
        rDrop_pct := 100.0 * (1.0 - fJ / rFluxBase_Lmh);
        bFoul := rDrop_pct > 15.0;                // 降 15% 触发化学清洗
    ELSE
        rDrop_pct := 0.0;
        bFoul := FALSE;                           // 无基准不判污堵
    END_IF;
    bOk := TRUE;""",
    sid="VS-MBR-34",
    accept=["产水 50 m3/h、面积 2000 m2、TMP 0.8 bar、基准 30 → 25 LMH、降 16.7%，bFoul=TRUE"]))

A(S("FC_DL_ChillerCopCalc", P, "冷水机组 COP 与负荷率",
    "COP = 制冷量/输入功率；负荷率 = 制冷量/额定制冷量。COP 随负荷率下降需报警。",
    "rCool_kW,REAL;rPower_kW,REAL;rRated_kW,REAL;rCopRated,REAL",
    "rCop,REAL;rLoadPct,REAL;bLowCop,BOOL;bOk,BOOL",
    "fCop",
    """    rCop := 0.0;
    rLoadPct := 0.0;
    bLowCop := FALSE;
    bOk := FALSE;
    IF rPower_kW <= 0.0 THEN
        bOk := FALSE;                             // 功率为零：机组停机，COP 无定义
        RETURN;
    END_IF;
    IF (rCool_kW < 0.0) OR (rRated_kW <= 0.0) THEN
        bOk := FALSE;                             // 制冷量负值或额定缺失
        RETURN;
    END_IF;
    fCop := rCool_kW / rPower_kW;
    rCop := LIMIT(0.0, fCop, 12.0);               // 理论上限 12（逆卡诺极限内）
    rLoadPct := LIMIT(0.0, 100.0 * rCool_kW / rRated_kW, 150.0);
    IF rCopRated > 0.0 THEN
        bLowCop := rCop < 0.85 * rCopRated;       // 低于额定 85% 判效率劣化
    ELSE
        bLowCop := FALSE;                         // 无额定值不判
    END_IF;
    bOk := TRUE;""",
    sid="VS-CHL-35",
    accept=["制冷 1200 kW、输入 220 kW、额定 1400、额定 COP 5.8 → COP 5.45、负荷 85.7%、不报警"]))

A(S("FC_DL_CoolingTowerApproachCalc", P, "冷却塔逼近度计算",
    "逼近度 = 出水温度 - 湿球温度；设计 4~5 ℃，超过 7 ℃ 说明填料老化或布水不均。",
    "rOutWater_C,REAL;rWetBulb_C,REAL;rInWater_C,REAL;rRangeSet_C,REAL",
    "rApproach_C,REAL;rRange_C,REAL;bPoor,BOOL;bOk,BOOL",
    "fA,REAL",
    """    rApproach_C := 0.0;
    rRange_C := 0.0;
    bPoor := FALSE;
    bOk := FALSE;
    IF (rWetBulb_C < -30.0) OR (rWetBulb_C > 45.0) THEN
        bOk := FALSE;                             // 湿球温度越界：湿度计失效
        RETURN;
    END_IF;
    IF rInWater_C <= rOutWater_C THEN
        bOk := FALSE;                             // 进水不高于出水：接管或测温错
        RETURN;
    END_IF;
    fA := rOutWater_C - rWetBulb_C;               // 逼近度
    rApproach_C := fA;
    rRange_C := rInWater_C - rOutWater_C;         // 温降（冷幅）
    IF fA < 0.0 THEN
        bOk := FALSE;                             // 逼近度为负：物理不可能
        RETURN;
    END_IF;
    bPoor := fA > 7.0;                            // 超 7 ℃ 判换热劣化
    bOk := TRUE;""",
    sid="VS-CT-36",
    accept=["出水 32、湿球 27、进水 37 → 逼近 5 ℃、冷幅 5 ℃"]))

A(S("FC_DL_AhuReheatDemandCalc", P, "空调箱再热需求判定",
    "送风温度低于设定需再热：Q = 1.2·L·(Ts - Tsup)，L 为风量 m3/s。",
    "rSupply_C,REAL;rSet_C,REAL;rAirflow_m3s,REAL;rRoomRh_pct,REAL",
    "rReheat_kW,REAL;bNeedReheat,BOOL;bOk,BOOL",
    "fDT,REAL;fQ",
    """    rReheat_kW := 0.0;
    bNeedReheat := FALSE;
    bOk := FALSE;
    IF rAirflow_m3s <= 0.0 THEN
        bOk := FALSE;                             // 无风量：风机停
        RETURN;
    END_IF;
    IF (rRoomRh_pct < 0.0) OR (rRoomRh_pct > 100.0) THEN
        bOk := FALSE;                             // 湿度越界
        RETURN;
    END_IF;
    fDT := rSet_C - rSupply_C;                    // 需升温量 K
    IF fDT <= 0.0 THEN
        rReheat_kW := 0.0;                        // 已高于设定，不需再热
        bNeedReheat := FALSE;
        bOk := TRUE;
        RETURN;
    END_IF;
    fQ := 1.2 * rAirflow_m3s * fDT;               // 1.2 = ρ·cp（kJ/(m3·K)）
    rReheat_kW := fQ;
    bNeedReheat := TRUE;
    bOk := TRUE;""",
    sid="VS-AHU-37",
    accept=["送风 18、设定 22、风量 2.0 m3/s → 9.6 kW"]))

A(S("FC_DL_CleanroomAchChk", P, "洁净室换气次数与压差校核",
    "ACH = 送风量/房间体积；压差换算为漏风量 Q = k·A·√(2Δp/ρ)。",
    "rSupply_m3h,REAL;rVolume_m3,REAL;rPressDiff_Pa,REAL;rAchMin,REAL",
    "rAch,REAL;bLowAch,BOOL;bOk,BOOL",
    "fAch",
    """    rAch := 0.0;
    bLowAch := FALSE;
    bOk := FALSE;
    IF rVolume_m3 <= 0.0 THEN
        bOk := FALSE;                             // 房间体积缺失
        RETURN;
    END_IF;
    IF rSupply_m3h <= 0.0 THEN
        bOk := FALSE;                             // 送风为零：洁净室已失效
        RETURN;
    END_IF;
    IF (rAchMin <= 0.0) OR (rAchMin > 100.0) THEN
        bOk := FALSE;                             // 最低换气次数越界（ISO 8 约 15~25 次/h）
        RETURN;
    END_IF;
    fAch := rSupply_m3h / rVolume_m3;
    rAch := fAch;
    bLowAch := fAch < rAchMin;
    IF (rPressDiff_Pa < 0.0) OR (rPressDiff_Pa > 100.0) THEN
        bLowAch := TRUE;                          // 压差异常（负压或过高）同判不合格
    END_IF;
    bOk := TRUE;""",
    sid="VS-CR-38",
    accept=["送风 3000 m3/h、体积 120 m3、压差 12 Pa、最低 20 次/h → 25 次/h，合格"]))

A(S("FC_DL_HeatExchStationCurveCalc", P, "换热站二次侧供温气候补偿",
    "供温 = Tset + K·(Tw - Tw0)；斜率 K 由设计工况两点确定，室外越冷供温越高。",
    "rOutdoor_C,REAL;rIndoorSet_C,REAL;rSlope,REAL;rIntercept_C,REAL;rSupplyMax_C",
    "rSupplySet_C,REAL;bSat,BOOL;bOk,BOOL",
    "fT",
    """    rSupplySet_C := 0.0;
    bSat := FALSE;
    bOk := FALSE;
    IF rSlope <= 0.0 THEN
        bOk := FALSE;                             // 补偿斜率非正：曲线反向，会越冷越降温
        RETURN;
    END_IF;
    IF (rOutdoor_C < -40.0) OR (rOutdoor_C > 30.0) THEN
        bOk := FALSE;                             // 室外温度越界
        RETURN;
    END_IF;
    IF rSupplyMax_C <= 0.0 THEN
        bOk := FALSE;                             // 最高供温缺失
        RETURN;
    END_IF;
    fT := rIndoorSet_C + rSlope * (20.0 - rOutdoor_C) + rIntercept_C;   // 以 20 ℃ 为基准
    IF fT > rSupplyMax_C THEN
        rSupplySet_C := rSupplyMax_C;             // 受管网耐温限制
        bSat := TRUE;
    ELSE
        rSupplySet_C := LIMIT(25.0, fT, rSupplyMax_C);
    END_IF;
    bOk := TRUE;""",
    sid="VS-HES-39",
    accept=["室外 -5、室内设定 20、斜率 1.2、截距 20、上限 75 → 50 ℃"]))

A(S("FC_DL_PasteurizationPUCalc", P, "巴氏杀菌致死率 PU 值累加",
    "PU = t·10^((T-60)/7)；60 ℃ 为基准，每升 7 ℃ 效力 ×10。",
    "rTemp_C,REAL;rHold_s,REAL;rPuMin,REAL",
    "rPU,REAL;rRate,REAL;bPass,BOOL;bOk,BOOL",
    "fRate,REAL",
    """    rPU := 0.0;
    rRate := 0.0;
    bPass := FALSE;
    bOk := FALSE;
    IF (rTemp_C < 50.0) OR (rTemp_C > 100.0) THEN
        bOk := FALSE;                             // 温度越界：巴氏段不可能
        RETURN;
    END_IF;
    IF (rHold_s <= 0.0) OR (rHold_s > 3600.0) THEN
        bOk := FALSE;                             // 保持时间越界
        RETURN;
    END_IF;
    IF rPuMin <= 0.0 THEN
        bOk := FALSE;                             // 工艺下限缺失
        RETURN;
    END_IF;
    fRate := EXPT(10.0, (rTemp_C - 60.0) / 7.0);  // 相对 60 ℃ 的效力倍数
    rRate := fRate;
    rPU := rHold_s / 60.0 * fRate;                // PU 以分钟为时间单位
    bPass := rPU >= rPuMin;
    bOk := TRUE;""",
    sid="VS-PAS-40",
    accept=["72 ℃ 保持 15 s、下限 15 → 效力 51.8、PU=12.95，不达标"]))

if __name__ == "__main__":
    for i, it in enumerate(B, 1):
        emit(it, "R179", i)
    print("batch3 落盘 %d 件" % len(B))
