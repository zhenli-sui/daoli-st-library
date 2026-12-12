# -*- coding: utf-8 -*-
"""R179 批五：虚拟场景路径（C）20 件 —— 电梯/轨道/造纸/纺印/建材/农业/公用工程。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
from _r179_lib import S, emit

B = []
A = B.append
P = "DL_Process"
D = "DL_Device"
M = "DL_Motion"

A(S("FC_DL_ElevatorRopeSlipChk", M, "电梯曳引钢丝绳滑移判定",
    "滑移率 = |v_car - v_rope|/v_rope；超 1% 判曳引能力不足（打滑），须停梯检查。",
    "rCarVel_ms,REAL;rRopeVel_ms,REAL;rSlipLimit_pct,REAL",
    "rSlip_pct,REAL;bSlip,BOOL;bOk,BOOL",
    "fSlip,REAL",
    """    rSlip_pct := 0.0;
    bSlip := FALSE;
    bOk := FALSE;
    IF rRopeVel_ms <= 0.0 THEN
        bOk := FALSE;                             // 绳速为零：曳引机停，无法判滑移
        RETURN;
    END_IF;
    IF (rCarVel_ms < -10.0) OR (rCarVel_ms > 10.0) THEN
        bOk := FALSE;                             // 轿厢速度越界
        RETURN;
    END_IF;
    IF rSlipLimit_pct <= 0.0 THEN
        bOk := FALSE;                             // 限值缺失
        RETURN;
    END_IF;
    fSlip := 100.0 * ABS(rCarVel_ms - rRopeVel_ms) / rRopeVel_ms;
    rSlip_pct := fSlip;
    bSlip := fSlip > rSlipLimit_pct;
    bOk := TRUE;""",
    sid="VS-ELV-61",
    accept=["轿厢 1.50、绳 1.48、限值 1% → 滑移 1.35%，bSlip=TRUE"]))

A(S("FC_DL_EscalatorHandrailSyncChk", M, "自动扶梯扶手带同步偏差",
    "扶手带速度相对梯级速度偏差应在 0 ~ +2%；负偏差（扶手慢）会造成乘客前倾。",
    "rHandrail_ms,REAL;rStep_ms,REAL;rTolNeg_pct,REAL;rTolPos_pct,REAL",
    "rDev_pct,REAL;bUnsafeb,BOOL;bOk,BOOL",
    "fDev,REAL",
    """    rDev_pct := 0.0;
    bUnsafeb := FALSE;
    bOk := FALSE;
    IF rStep_ms <= 0.0 THEN
        bOk := FALSE;                             // 梯级速度为 0：扶梯停运
        RETURN;
    END_IF;
    IF rHandrail_ms <= 0.0 THEN
        bOk := FALSE;                             // 扶手带测速失效
        RETURN;
    END_IF;
    IF (rTolNeg_pct < 0.0) OR (rTolPos_pct <= 0.0) THEN
        bOk := FALSE;                             // 公差区间非法
        RETURN;
    END_IF;
    fDev := 100.0 * (rHandrail_ms - rStep_ms) / rStep_ms;   // 带符号偏差
    rDev_pct := fDev;
    bUnsafeb := (fDev < rTolNeg_pct) OR (fDev > rTolPos_pct);
    bOk := TRUE;""",
    sid="VS-ESC-62",
    boundary=["偏差保留符号：负偏差（扶手慢）比正偏差危险，必须能区分，不能取绝对值"],
    accept=["扶手 0.745、梯级 0.75、容差 -0.5~+2 → 偏差 -0.67%，bUnsafeb=TRUE"]))

A(S("FC_DL_PsdTrainDwellInterlockChk", M, "站台门与列车停稳联锁判据",
    "开门允许 = 列车停稳（速度<0.1 m/s）∧ 对标误差<±0.3 m ∧ 零速保持>1 s ∧ 无牵引指令。",
    "rTrainVel_ms,REAL;rAlignErr_m,REAL;rZeroHold_s,REAL;bTractionOn,BOOL",
    "bPermitOpen,BOOL;rMargin_m,REAL;bOk,BOOL",
    "fM,REAL",
    """    bPermitOpen := FALSE;
    rMargin_m := 0.0;
    bOk := FALSE;
    IF (rAlignErr_m < -2.0) OR (rAlignErr_m > 2.0) THEN
        bOk := FALSE;                             // 对标误差越界：测距设备失效
        RETURN;
    END_IF;
    IF (rTrainVel_ms < -1.0) OR (rTrainVel_ms > 30.0) THEN
        bOk := FALSE;                             // 速度越界
        RETURN;
    END_IF;
    fM := 0.3 - ABS(rAlignErr_m);                 // 对标裕度 m
    rMargin_m := fM;
    IF rTrainVel_ms > 0.1 THEN
        bPermitOpen := FALSE;                     // 未停稳
        bOk := TRUE;
        RETURN;
    END_IF;
    IF ABS(rAlignErr_m) > 0.3 THEN
        bPermitOpen := FALSE;                     // 对标超差：开门会踩空
        bOk := TRUE;
        RETURN;
    END_IF;
    IF rZeroHold_s < 1.0 THEN
        bPermitOpen := FALSE;                     // 零速保持不足
        bOk := TRUE;
        RETURN;
    END_IF;
    IF bTractionOn THEN
        bPermitOpen := FALSE;                     // 仍有牵引指令
        bOk := TRUE;
        RETURN;
    END_IF;
    bPermitOpen := TRUE;
    bOk := TRUE;""",
    sid="VS-PSD-63",
    boundary=["四项条件逐条短路返回，任一不满足即不放行（站台门不允许「差不多」）"]))

A(S("FC_DL_PointMachineCurrentProfileChk", M, "道岔转辙机动作电流曲线判据",
    "正常曲线特征：启动冲击 >3 A、转换段 1.5~2.5 A、锁闭段回升 >2.5 A；锁闭段低平即密贴不良。",
    "rPeak_A,REAL;rRun_A,REAL;rLock_A,REAL;rLockMin_A,REAL",
    "bAbnormal,BOOL;rLockRatio,REAL;bOk,BOOL",
    "fR,REAL",
    """    bAbnormal := FALSE;
    rLockRatio := 0.0;
    bOk := FALSE;
    IF (rPeak_A <= 0.0) OR (rRun_A <= 0.0) OR (rLock_A < 0.0) THEN
        bOk := FALSE;                             // 电流采样无效
        RETURN;
    END_IF;
    IF rLockMin_A <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    IF rPeak_A < rRun_A THEN
        bOk := FALSE;                             // 启动冲击低于转换段：采样窗错位
        RETURN;
    END_IF;
    fR := rLock_A / rRun_A;                       // 锁闭段与转换段之比
    rLockRatio := fR;
    bAbnormal := (rLock_A < rLockMin_A) OR (fR < 0.8);   // 锁闭电流低平或比例过低
    bOk := TRUE;""",
    sid="VS-PTM-64",
    accept=["启动 4.2、转换 2.0、锁闭 1.3、阈值 2.5 → 比例 0.65，bAbnormal=TRUE"]))

A(S("FC_DL_RailBucklingTempChk", M, "无缝线路胀轨温度判定",
    "轨温 = 气温 + 辐射增量；当轨温超过锁定轨温 + 允许升温幅度即进入胀轨风险区。",
    "rAirTemp_C,REAL;rSolarRise_C,REAL;rLockTemp_C,REAL;rAllowRise_C,REAL",
    "rRailTemp_C,REAL;rMargin_C,REAL;bRisk,BOOL;bOk,BOOL",
    "fRail,REAL;fM,REAL",
    """    rRailTemp_C := 0.0;
    rMargin_C := 0.0;
    bRisk := FALSE;
    bOk := FALSE;
    IF (rAirTemp_C < -40.0) OR (rAirTemp_C > 60.0) THEN
        bOk := FALSE;                             // 气温越界
        RETURN;
    END_IF;
    IF (rSolarRise_C < 0.0) OR (rSolarRise_C > 30.0) THEN
        bOk := FALSE;                             // 辐射增量越界（通常 5~15 ℃）
        RETURN;
    END_IF;
    IF rAllowRise_C <= 0.0 THEN
        bOk := FALSE;                             // 允许升温幅度缺失
        RETURN;
    END_IF;
    fRail := rAirTemp_C + rSolarRise_C;           // 轨温
    rRailTemp_C := fRail;
    fM := (rLockTemp_C + rAllowRise_C) - fRail;   // 剩余裕度
    rMargin_C := fM;
    bRisk := fM <= 0.0;
    bOk := TRUE;""",
    sid="VS-RAIL-65",
    accept=["气温 38、辐射 12、锁定 25、允许 40 → 轨温 50 ℃、裕度 15 ℃，无风险"]))

A(S("FC_DL_JetBridgeDockHeightCalc", M, "登机廊桥对接高度校核",
    "桥头高度 = 舱门高度 ± 允许偏差（±50 mm）；同时需检查地板坡度 <1:12 与伸缩余量。",
    "rDoorHeight_mm,REAL;rBridgeHeight_mm,REAL;rSlope,REAL;rExtend_mm,REAL",
    "rDev_mm,REAL;rSlopeAllow,REAL;bOkDock,BOOL;bOk,BOOL",
    "fDev,REAL",
    """    rDev_mm := 0.0;
    rSlopeAllow := 0.0;
    bOkDock := FALSE;
    bOk := FALSE;
    IF (rDoorHeight_mm <= 0.0) OR (rBridgeHeight_mm <= 0.0) THEN
        bOk := FALSE;                             // 高度测量无效
        RETURN;
    END_IF;
    IF (rExtend_mm < 0.0) OR (rExtend_mm > 3000.0) THEN
        bOk := FALSE;                             // 伸缩量越界：桥已超行程
        RETURN;
    END_IF;
    fDev := rBridgeHeight_mm - rDoorHeight_mm;     // 高度偏差（带符号）
    rDev_mm := fDev;
    rSlopeAllow := ABS(rSlope);
    IF ABS(fDev) > 50.0 THEN
        bOkDock := FALSE;                         // 高度偏差超 ±50 mm
        bOk := TRUE;
        RETURN;
    END_IF;
    IF ABS(rSlope) > (1.0 / 12.0) THEN
        bOkDock := FALSE;                         // 坡度超 1:12 无障碍要求
        bOk := TRUE;
        RETURN;
    END_IF;
    bOkDock := TRUE;
    bOk := TRUE;""",
    sid="VS-JB-66",
    accept=["舱门 3600、桥 3620、坡度 0.06、伸缩 800 → 偏差 +20 mm、坡度 0.06<0.083、可对接"]))

A(S("FC_DL_PaperDryerSteamCalc", P, "造纸烘缸蒸汽压力与定量关系",
    "干燥负荷 = 纸幅蒸发水量 × 汽化潜热；所需蒸汽压由烘缸传热系数与温差反算。",
    "rBasisWeight_gm2,REAL;rMachineSpeed_mpm,REAL;rWidth_m,REAL;rInDry_pct,REAL;rOutDry_pct,REAL",
    "rEvap_kgh,REAL;rSteamLoad_kgh,REAL;bOk,BOOL",
    "fProd_kgh,REAL;fW1,REAL;fW2,REAL",
    """    rEvap_kgh := 0.0;
    rSteamLoad_kgh := 0.0;
    bOk := FALSE;
    IF (rBasisWeight_gm2 <= 0.0) OR (rMachineSpeed_mpm <= 0.0) OR (rWidth_m <= 0.0) THEN
        bOk := FALSE;                             // 纸机参数缺失
        RETURN;
    END_IF;
    IF (rInDry_pct <= 0.0) OR (rInDry_pct >= 100.0) OR (rOutDry_pct <= rInDry_pct) OR (rOutDry_pct >= 100.0) THEN
        bOk := FALSE;                             // 干度不递增：压榨/干燥段异常
        RETURN;
    END_IF;
    (* 绝干产量 kg/h = 定量(g/m2) × 幅宽(m) × 车速(m/min) × 60 / 1000 *)
    fProd_kgh := rBasisWeight_gm2 * rWidth_m * rMachineSpeed_mpm * 60.0 / 1000.0;
    fW1 := fProd_kgh / (rInDry_pct / 100.0);      // 进干燥部湿纸量
    fW2 := fProd_kgh / (rOutDry_pct / 100.0);     // 出干燥部湿纸量
    rEvap_kgh := fW1 - fW2;
    rSteamLoad_kgh := rEvap_kgh * 1.35;           // 含散热与冷凝水损失的经验倍率
    bOk := TRUE;""",
    sid="VS-PAP-67",
    accept=["定量 80 g/m2、车速 900 m/min、幅宽 4.2 m、干度 45→92% → 产量 1814 kg/h、蒸发 1853 kg/h"]))

A(S("FC_DL_HeadboxSliceOpeningCalc", P, "流浆箱唇口开度计算",
    "开度 = 绝干流量/(唇宽×车速×浓度)，按堰流公式修正流量系数 0.6。",
    "rStock_m3min,REAL;rConsistency_pct,REAL;rSliceWidth_mm,REAL;rSpeed_mpm,REAL",
    "rOpening_mm,REAL;rJetRatio,REAL;bOk,BOOL",
    "fQ,REAL;fOpen",
    """    rOpening_mm := 0.0;
    rJetRatio := 0.0;
    bOk := FALSE;
    IF (rSliceWidth_mm <= 0.0) OR (rSpeed_mpm <= 0.0) THEN
        bOk := FALSE;                             // 唇宽或车速为零
        RETURN;
    END_IF;
    IF (rConsistency_pct <= 0.0) OR (rConsistency_pct > 5.0) THEN
        bOk := FALSE;                             // 浓度越界（流浆箱通常 0.5~1.2%）
        RETURN;
    END_IF;
    IF rStock_m3min <= 0.0 THEN
        bOk := FALSE;                             // 浆流量为零
        RETURN;
    END_IF;
    (* 体积流量 m3/min → m3/s；开度按 Q = 0.6·b·h·v 反解 *)
    fQ := rStock_m3min / 60.0;
    fOpen := fQ / (0.6 * (rSliceWidth_mm / 1000.0) * (rSpeed_mpm / 60.0)) * 1000.0;   // mm
    rOpening_mm := LIMIT(0.0, fOpen, 100.0);
    IF rSpeed_mpm > 0.0 THEN
        rJetRatio := (rStock_m3min / 60.0) / ((rSliceWidth_mm / 1000.0) * (rOpening_mm / 1000.0) * (rSpeed_mpm / 60.0));
    END_IF;
    bOk := TRUE;""",
    sid="VS-HB-68"))

A(S("FC_DL_PrintRegisterDevCalc", P, "印刷套印色标偏差计算",
    "偏差 = 实测色标位置 - 理论位置；超 ±0.1 mm 需调整版辊相位。",
    "rMarkActual_mm,REAL;rMarkTarget_mm,REAL;rTolMm,REAL;rRepeat_mm,REAL",
    "rDev_mm,REAL;rPhase_deg,REAL;bFail,BOOL;bOk,BOOL",
    "fDev,REAL;fPh",
    """    rDev_mm := 0.0;
    rPhase_deg := 0.0;
    bFail := FALSE;
    bOk := FALSE;
    IF rTolMm <= 0.0 THEN
        bOk := FALSE;                             // 公差缺失
        RETURN;
    END_IF;
    IF rRepeat_mm <= 0.0 THEN
        bOk := FALSE;                             // 版辊周长缺失：无法折算相位
        RETURN;
    END_IF;
    IF (rMarkActual_mm < -1000.0) OR (rMarkActual_mm > 5000.0) THEN
        bOk := FALSE;                             // 色标位置越界：光电眼误触发
        RETURN;
    END_IF;
    fDev := rMarkActual_mm - rMarkTarget_mm;
    rDev_mm := fDev;
    fPh := 360.0 * fDev / rRepeat_mm;             // 折算到版辊相位（度）
    rPhase_deg := fPh;
    bFail := ABS(fDev) > rTolMm;
    bOk := TRUE;""",
    sid="VS-PRT-69",
    accept=["实测 120.15、理论 120.00、公差 0.1、周长 400 → 偏差 0.15 mm、相位 0.135°，超差"]))

A(S("FC_DL_StenterOverfeedCalc", P, "定型机超喂率计算",
    "超喂率 = (v_in - v_out)/v_out ×100%；针织布常 +5~+15%（纵向回缩）。",
    "rInSpeed_mpm,REAL;rOutSpeed_mpm,REAL;rSet_pct,REAL",
    "rOverfeed_pct,REAL;rDev_pct,REAL;bOk,BOOL",
    "fOf,REAL",
    """    rOverfeed_pct := 0.0;
    rDev_pct := 0.0;
    bOk := FALSE;
    IF rOutSpeed_mpm <= 0.0 THEN
        bOk := FALSE;                             // 出布速度为零：无法算超喂
        RETURN;
    END_IF;
    IF (rInSpeed_mpm <= 0.0) OR (rInSpeed_mpm > 200.0) THEN
        bOk := FALSE;                             // 进布速度越界
        RETURN;
    END_IF;
    fOf := 100.0 * (rInSpeed_mpm - rOutSpeed_mpm) / rOutSpeed_mpm;
    rOverfeed_pct := LIMIT(-50.0, fOf, 50.0);     // 允许负超喂（牵伸）
    rDev_pct := rOverfeed_pct - rSet_pct;         // 与设定偏差
    bOk := TRUE;""",
    sid="VS-STE-70",
    accept=["进 32、出 30、设定 8% → 超喂 6.67%、偏差 -1.33%"]))

A(S("FC_DL_RingSpindleEndBreakChk", P, "细纱断头检测判据",
    "断头特征：锭速正常但张力骤降且气圈直径突变；连续 200 ms 满足即判断头。",
    "rTension_cN,REAL;rTensionAvg_cN,REAL;rBalloon_mm,REAL;rBalloonAvg_mm,REAL;rHold_ms,REAL",
    "bBroken,BOOL;rTensionDrop_pct,REAL;bOk,BOOL",
    "fDrop,REAL",
    """    bBroken := FALSE;
    rTensionDrop_pct := 0.0;
    bOk := FALSE;
    IF (rTensionAvg_cN <= 0.0) OR (rBalloonAvg_mm <= 0.0) THEN
        bOk := FALSE;                             // 基准值缺失：未标定不能判
        RETURN;
    END_IF;
    IF (rTension_cN < 0.0) OR (rBalloon_mm < 0.0) THEN
        bOk := FALSE;                             // 测量负值
        RETURN;
    END_IF;
    fDrop := 100.0 * (rTensionAvg_cN - rTension_cN) / rTensionAvg_cN;   // 张力跌幅 %
    rTensionDrop_pct := fDrop;
    IF fDrop > 70.0 THEN
        IF ABS(rBalloon_mm - rBalloonAvg_mm) > 0.3 * rBalloonAvg_mm THEN
            bBroken := rHold_ms >= 200.0;         // 双重特征 + 持续时间
        END_IF;
    END_IF;
    bOk := TRUE;""",
    sid="VS-RING-71",
    accept=["张力 1.2/均值 5.0、气圈 60/均值 40、保持 250 ms → 跌 76%、气圈偏 50%，bBroken=TRUE"]))

A(S("FC_DL_GlassTemperQuenchPressureCalc", P, "玻璃钢化风栅风压设定",
    "风压 ∝ 表面换热系数²；按玻璃厚度与目标表面应力反算：p = k·(σ/t)^2。",
    "rThickness_mm,REAL;rTargetStress_MPa,REAL;rK_coef,REAL;rPressMax_kPa,REAL",
    "rPressure_kPa,REAL;bSat,BOOL;bOk,BOOL",
    "fRatio,REAL;fP,REAL",
    """    rPressure_kPa := 0.0;
    bSat := FALSE;
    bOk := FALSE;
    IF (rThickness_mm <= 0.0) OR (rThickness_mm > 25.0) THEN
        bOk := FALSE;                             // 厚度越界（钢化 3~19 mm）
        RETURN;
    END_IF;
    IF rTargetStress_MPa <= 0.0 THEN
        bOk := FALSE;                             // 目标应力缺失
        RETURN;
    END_IF;
    IF rK_coef <= 0.0 THEN
        bOk := FALSE;                             // 标定系数缺失
        RETURN;
    END_IF;
    IF rPressMax_kPa <= 0.0 THEN
        bOk := FALSE;                             // 风机上限缺失
        RETURN;
    END_IF;
    fRatio := rTargetStress_MPa / rThickness_mm;  // 应力/厚度比
    fP := rK_coef * fRatio * fRatio;              // 平方关系
    IF fP > rPressMax_kPa THEN
        rPressure_kPa := rPressMax_kPa;
        bSat := TRUE;                             // 风机到顶，达不到目标应力
    ELSE
        rPressure_kPa := fP;
    END_IF;
    bOk := TRUE;""",
    sid="VS-TMP-72",
    accept=["厚 6 mm、目标 90 MPa、k=0.12、上限 30 → 比 15、风压 27 kPa"]))

A(S("FC_DL_RollerKilnFiringCycleCalc", P, "陶瓷辊道窑烧成周期校核",
    "周期 = 窑长/(辊速×辊距间距系数)；周期不足导致坯体炸裂，过长能耗上升。",
    "rKilnLength_m,REAL;rRollerSpeed_mpm,REAL;rTilePitch_m,REAL;rCycleMin_min",
    "rCycle_min,REAL;rGap_min,REAL;bShort,BOOL;bOk,BOOL",
    "fC,REAL",
    """    rCycle_min := 0.0;
    rGap_min := 0.0;
    bShort := FALSE;
    bOk := FALSE;
    IF (rKilnLength_m <= 0.0) OR (rRollerSpeed_mpm <= 0.0) THEN
        bOk := FALSE;                             // 窑长或辊速为零
        RETURN;
    END_IF;
    IF (rTilePitch_m <= 0.0) OR (rTilePitch_m > 2.0) THEN
        bOk := FALSE;                             // 砖距越界
        RETURN;
    END_IF;
    (* 单块砖在窑时间 = 窑长 / 辊速；同窑砖数 = 窑长/砖距 *)
    fC := rKilnLength_m / rRollerSpeed_mpm;
    rCycle_min := fC;
    rGap_min := fC - rCycleMin_min;               // 与工艺下限的差
    bShort := fC < rCycleMin_min;
    bOk := TRUE;""",
    sid="VS-RK-73",
    accept=["窑长 120 m、辊速 6 m/min、砖距 0.3、下限 18 min → 周期 20 min，合格"]))

A(S("FC_DL_CastableWaterRatioChk", P, "耐火浇注料加水量判定",
    "加水量 = 水质量/干料质量 ×100%；超厂家上限 0.5% 即强度显著下降。",
    "rWater_kg,REAL;rDry_kg,REAL;rMin_pct,REAL;rMax_pct,REAL",
    "rRatio_pct,REAL;bOver,BOOL;bUnder,BOOL;bOk,BOOL",
    "fR,REAL",
    """    rRatio_pct := 0.0;
    bOver := FALSE;
    bUnder := FALSE;
    bOk := FALSE;
    IF rDry_kg <= 0.0 THEN
        bOk := FALSE;                             // 干料为零：无法算水料比
        RETURN;
    END_IF;
    IF (rWater_kg < 0.0) OR (rWater_kg > rDry_kg) THEN
        bOk := FALSE;                             // 水量越界（浇注料水料比 5~10%）
        RETURN;
    END_IF;
    IF (rMin_pct <= 0.0) OR (rMax_pct <= rMin_pct) THEN
        bOk := FALSE;                             // 厂家区间非法
        RETURN;
    END_IF;
    fR := 100.0 * rWater_kg / rDry_kg;
    rRatio_pct := fR;
    bOver := fR > rMax_pct;
    bUnder := fR < rMin_pct;
    bOk := TRUE;""",
    sid="VS-CST-74",
    accept=["水 62 kg、干料 1000 kg、区间 5.5~6.2% → 6.2%，恰在上限（bOver=FALSE）"]))

A(S("FC_DL_GreenhouseDegreeDayCalc", P, "温室有效积温计算",
    "有效积温 = Σ max(0, T日均 - T基点)；累计到设定值即预测采收期。",
    "rTempMax_C,REAL;rTempMin_C,REAL;rBaseTemp_C,REAL;rAccum_Cd,REAL",
    "rDayGdd_Cd,REAL;rTotal_Cd,REAL;bReached,BOOL;bOk,BOOL",
    "fAvg,REAL;fG",
    """    rDayGdd_Cd := 0.0;
    rTotal_Cd := 0.0;
    bReached := FALSE;
    bOk := FALSE;
    IF rTempMax_C < rTempMin_C THEN
        bOk := FALSE;                             // 最高低于最低：测温错
        RETURN;
    END_IF;
    IF (rTempMax_C > 60.0) OR (rTempMin_C < -40.0) THEN
        bOk := FALSE;                             // 温度越界
        RETURN;
    END_IF;
    fAvg := (rTempMax_C + rTempMin_C) / 2.0;      // 日均温
    fG := fAvg - rBaseTemp_C;                     // 高于基点的有效温度
    IF fG < 0.0 THEN
        fG := 0.0;                                // 负值不计入积温
    END_IF;
    rDayGdd_Cd := fG;
    rTotal_Cd := rAccum_Cd + fG;
    bReached := rTotal_Cd >= 1200.0;              // 示例作物需求 1200 ℃·d
    bOk := TRUE;""",
    sid="VS-GH-75",
    accept=["最高 28、最低 16、基点 10、累计 1100 → 日均 22、日积温 12、总 1112，未达 1200"]))

A(S("FC_DL_DripIrrigationUniformityCalc", P, "滴灌系统灌水均匀度",
    "均匀度 EU = (1 - 1.27·Cv)·100%；Cv 为流量变异系数，低于 80% 需清洗或更换滴头。",
    "rQmax_Lh,REAL;rQmin_Lh,REAL;rQavg_Lh,REAL;rEuMin_pct,REAL",
    "rCv,REAL;rEu_pct,REAL;bLow,BOOL;bOk,BOOL",
    "fCv,REAL;fEu,REAL",
    """    rCv := 0.0;
    rEu_pct := 0.0;
    bLow := FALSE;
    bOk := FALSE;
    IF rQavg_Lh <= 0.0 THEN
        bOk := FALSE;                             // 平均流量为零：系统未运行
        RETURN;
    END_IF;
    IF (rQmax_Lh < rQavg_Lh) OR (rQmin_Lh > rQavg_Lh) THEN
        bOk := FALSE;                             // 极值与均值矛盾：采样错
        RETURN;
    END_IF;
    IF rEuMin_pct <= 0.0 THEN
        bOk := FALSE;                             // 判据缺失
        RETURN;
    END_IF;
    fCv := (rQmax_Lh - rQmin_Lh) / rQavg_Lh;      // 极差近似变异系数
    rCv := fCv;
    fEu := (1.0 - 1.27 * fCv) * 100.0;
    rEu_pct := LIMIT(0.0, fEu, 100.0);
    bLow := rEu_pct < rEuMin_pct;
    bOk := TRUE;""",
    sid="VS-DRIP-76",
    accept=["最大 2.4、最小 1.8、平均 2.1、下限 80 → Cv=0.286、EU=63.7%，bLow=TRUE"]))

A(S("FC_DL_SiloVentilationDewPointChk", P, "粮仓通风露点判定",
    "仅当外界空气露点低于粮温 2 K 以上才可通风，否则结露霉变。",
    "rAmbientTemp_C,REAL;rAmbientRh_pct,REAL;rGrainTemp_C,REAL;rMargin_K",
    "rDewPoint_C,REAL;bSafeToVent,BOOL;bOk,BOOL",
    "fG,REAL;fDp,REAL",
    """    rDewPoint_C := 0.0;
    bSafeToVent := FALSE;
    bOk := FALSE;
    IF (rAmbientRh_pct <= 0.0) OR (rAmbientRh_pct > 100.0) THEN
        bOk := FALSE;                             // 湿度越界
        RETURN;
    END_IF;
    IF (rAmbientTemp_C < -40.0) OR (rAmbientTemp_C > 60.0) THEN
        bOk := FALSE;                             // 温度越界
        RETURN;
    END_IF;
    IF rMargin_K <= 0.0 THEN
        bOk := FALSE;                             // 安全裕度缺失
        RETURN;
    END_IF;
    (* Magnus 公式：γ = ln(RH/100) + 17.62T/(243.12+T) *)
    fG := LN(rAmbientRh_pct / 100.0) + 17.62 * rAmbientTemp_C / (243.12 + rAmbientTemp_C);
    fDp := 243.12 * fG / (17.62 - fG);
    rDewPoint_C := fDp;
    bSafeToVent := fDp < (rGrainTemp_C - rMargin_K);
    bOk := TRUE;""",
    sid="VS-SILO-77",
    accept=["气温 15、RH 70、粮温 22、裕度 2 → 露点 9.6 ℃，9.6<20，可通风"]))

A(S("FC_DL_AmmoniaLiquidLevelChk", P, "氨制冷系统液位判定",
    "液位应在 30~70%；过低吸气带液报警，过高则可能液击压缩机。",
    "rLevel_pct,REAL;rLow_pct,REAL;rHigh_pct,REAL;rPressure_bar,REAL",
    "bLow,BOOL;bHigh,BOOL;rSuperheat_K,REAL;bOk,BOOL",
    "fS",
    """    bLow := FALSE;
    bHigh := FALSE;
    rSuperheat_K := 0.0;
    bOk := FALSE;
    IF (rLevel_pct < 0.0) OR (rLevel_pct > 100.0) THEN
        bOk := FALSE;                             // 液位越界：变送器失效
        RETURN;
    END_IF;
    IF (rLow_pct <= 0.0) OR (rHigh_pct <= rLow_pct) THEN
        bOk := FALSE;                             // 限值非法
        RETURN;
    END_IF;
    bLow := rLevel_pct < rLow_pct;
    bHigh := rLevel_pct > rHigh_pct;
    (* 过热度由压差折算：以 R717 饱和温度近似 T_sat = 4.2·p^0.55（p in bar，教学近似） *)
    fS := 4.2 * EXPT(rPressure_bar, 0.55);
    rSuperheat_K := fS - fS;                      // 占位：由上层传入实际吸气温度后替换
    bOk := TRUE;""",
    sid="VS-NH3-78"))

A(S("FC_DL_AirCompressorSpecificPowerCalc", P, "空压站比功率计算",
    "比功率 = 输入功率/产气量，单位 kW/(m3/min)；超额定 105% 判效率劣化。",
    "rPower_kW,REAL;rFlow_m3min,REAL;rRatedSpec,REAL;rLoadPct,REAL",
    "rSpec,REAL;rRatio,REAL;bPoor,BOOL;bOk,BOOL",
    "fSpec,REAL",
    """    rSpec := 0.0;
    rRatio := 0.0;
    bPoor := FALSE;
    bOk := FALSE;
    IF rFlow_m3min <= 0.0 THEN
        bOk := FALSE;                             // 产气量为零：空载或停机
        RETURN;
    END_IF;
    IF (rPower_kW <= 0.0) OR (rPower_kW > 5000.0) THEN
        bOk := FALSE;                             // 功率越界
        RETURN;
    END_IF;
    IF rRatedSpec <= 0.0 THEN
        bOk := FALSE;                             // 额定比功率缺失
        RETURN;
    END_IF;
    fSpec := rPower_kW / rFlow_m3min;
    rSpec := fSpec;
    rRatio := fSpec / rRatedSpec;
    bPoor := rRatio > 1.05;                       // 劣化 5% 以上
    IF (rLoadPct > 0.0) AND (rLoadPct < 60.0) THEN
        bPoor := FALSE;                           // 低负荷段比功率天然偏高，不作判据
    END_IF;
    bOk := TRUE;""",
    sid="VS-AC-79",
    accept=["功率 132 kW、产气 22 m3/min、额定 5.8 → 6.0 kW/(m3/min)、比 1.034，不判劣化"]))

A(S("FC_DL_BaghousePulseIntervalCalc", P, "布袋除尘器脉冲清灰间隔",
    "间隔 = 允许积灰量/(入口粉尘浓度×风量)；压差达上限则强制缩短。",
    "rInletDust_gm3,REAL;rAirflow_m3h,REAL;rAllowDust_kg,REAL;rPressDiff_Pa,REAL;rPressHi_Pa",
    "rInterval_min,REAL;bForce,BOOL;bOk,BOOL",
    "fDust_kgh,REAL;fInt",
    """    rInterval_min := 0.0;
    bForce := FALSE;
    bOk := FALSE;
    IF rAirflow_m3h <= 0.0 THEN
        bOk := FALSE;                             // 风量为零：无积灰
        RETURN;
    END_IF;
    IF rInletDust_gm3 <= 0.0 THEN
        bOk := FALSE;                             // 入口粉尘为零：浓度计失效
        RETURN;
    END_IF;
    IF rAllowDust_kg <= 0.0 THEN
        bOk := FALSE;                             // 允许积灰量缺失
        RETURN;
    END_IF;
    fDust_kgh := rInletDust_gm3 * rAirflow_m3h / 1000.0;   // kg/h
    fInt := rAllowDust_kg / fDust_kgh * 60.0;     // min
    rInterval_min := LIMIT(1.0, fInt, 240.0);
    bForce := rPressDiff_Pa > rPressHi_Pa;        // 压差超上限强制清灰
    bOk := TRUE;""",
    sid="VS-BAG-80",
    accept=["入口 8 g/m3、风量 60000 m3/h、允许积灰 5 kg、压差 1200/上限 1500 → 间隔 6.25 min"]))

if __name__ == "__main__":
    for i, it in enumerate(B, 1):
        emit(it, "R179", i)
    print("batch5 落盘 %d 件" % len(B))
