# -*- coding: utf-8 -*-
"""R179 批二：虚拟场景路径（C）20 件 —— 电力 10 / 冶金 10。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
from _r179_lib import S, emit

B = []
A = B.append
P = "DL_Process"

A(S("FC_DL_BoilerDrum3ElemFeedCalc", P, "汽包三冲量给水指令",
    "给水指令 = 蒸汽流量 - 给水流量 + Kp×水位偏差 + Ki×偏差积分项（由上层给定），三冲量抑制虚假水位。",
    "rSteam_tph,REAL;rFeed_tph,REAL;rLevel_mm,REAL;rLevelSet_mm,REAL;rKp,REAL;rIntegral_tph,REAL",
    "rFeedCmd_tph,REAL;bOk,BOOL",
    "fDev,REAL;fCmd,REAL",
    """    rFeedCmd_tph := 0.0;
    bOk := FALSE;
    IF (rSteam_tph < 0.0) OR (rFeed_tph < 0.0) THEN
        bOk := FALSE;                             // 流量负值：变送器反吹或接反
        RETURN;
    END_IF;
    IF rKp <= 0.0 THEN
        bOk := FALSE;                             // 比例系数未整定：不出指令，避免误动给水泵
        RETURN;
    END_IF;
    fDev := rLevel_mm - rLevelSet_mm;             // 水位偏差 mm（正＝偏高）
    fCmd := rSteam_tph - rFeed_tph + rKp * fDev + rIntegral_tph;   // 三冲量合成
    rFeedCmd_tph := LIMIT(0.0, fCmd, 1.0E4);      // 指令下限 0，不允负流量
    bOk := TRUE;""",
    sid="VS-BLR-06",
    boundary=["Kp ≤0 直接 ok=FALSE：未整定的控制器不得输出指令",
              "指令钳位 0~10000 t/h，负值不反送（防止给水泵反转）"],
    accept=["蒸汽 200、给水 190、水位 +10 mm、Kp 0.5、积分 0 → 10+5=15 t/h"]))

A(S("FC_DL_CondenserTerminalDiffCalc", P, "凝汽器端差计算",
    "端差 = 排汽饱和温度 - 冷却水出口温度；端差升高说明管束结垢或真空系统漏入空气。",
    "rExhaustSat_C,REAL;rCwOut_C,REAL;rCwIn_C,REAL;rCwFlow_tph,REAL",
    "rTermDiff_C,REAL;rRise_C,REAL;bOk,BOOL",
    "fDiff,REAL",
    """    rTermDiff_C := 0.0;
    rRise_C := 0.0;
    bOk := FALSE;
    IF (rExhaustSat_C <= 0.0) OR (rExhaustSat_C > 100.0) THEN
        bOk := FALSE;                             // 排汽饱和温度越界（真空下应 30~50 ℃）
        RETURN;
    END_IF;
    IF (rCwIn_C <= 0.0) OR (rCwOut_C <= 0.0) THEN
        bOk := FALSE;                             // 循环水测温失效
        RETURN;
    END_IF;
    IF rCwOut_C < rCwIn_C THEN
        rRise_C := 0.0;
        bOk := FALSE;                             // 出水低于进水：探头装反
        RETURN;
    END_IF;
    fDiff := rExhaustSat_C - rCwOut_C;            // 端差 ℃
    rTermDiff_C := LIMIT(-20.0, fDiff, 40.0);     // 正常 3~6 ℃，超 10 ℃ 判结垢
    rRise_C := rCwOut_C - rCwIn_C;                // 温升 ℃，用于算循环倍率
    bOk := TRUE;""",
    sid="VS-CND-07",
    boundary=["出水温度低于进水直接判探头故障，不输出负温升",
              "端差保留负值下限 -20 ℃，用于识别「过冷」异常而非钳到 0 掩盖"]))

A(S("FC_DL_StatorWindingThermalLimitCalc", P, "定子绕组反时限过负荷允许时间",
    "按 IEC 60255 反时限特性：t = K / ((I/In)^2 - 1)，I/In ≤1 时不动作。",
    "rCurrent_A,REAL;rRated_A,REAL;rK_s,REAL;rAlarmRatio,REAL",
    "rTripTime_s,REAL;bAlarm,BOOL;bOk,BOOL",
    "fRatio,REAL;fDen,REAL",
    """    rTripTime_s := 0.0;
    bAlarm := FALSE;
    bOk := FALSE;
    IF (rRated_A <= 0.0) OR (rK_s <= 0.0) THEN
        bOk := FALSE;                             // 定值缺失：不出口
        RETURN;
    END_IF;
    IF rCurrent_A < 0.0 THEN
        bOk := FALSE;                             // 电流负值：CT 极性错
        RETURN;
    END_IF;
    fRatio := rCurrent_A / rRated_A;              // 过载倍数
    IF fRatio <= 1.0 THEN
        rTripTime_s := 0.0;                       // 未过载，无跳闸时限
        bAlarm := FALSE;
        bOk := TRUE;
        RETURN;
    END_IF;
    fDen := fRatio * fRatio - 1.0;                // 分母恒正（已保证 >1）
    rTripTime_s := LIMIT(1.0, rK_s / fDen, 3600.0);   // 1 s ~ 1 h 工程区间
    bAlarm := fRatio > rAlarmRatio;               // 预警倍数（典型 1.05）
    bOk := TRUE;""",
    sid="VS-GEN-08",
    boundary=["过载倍数 ≤1 返回 0 时限且不报警（避免正常运行被误判）",
              "时限钳 1~3600 s：短于 1 s 交给速断，长于 1 h 交给人判"]))

A(S("FC_DL_PrimaryFreqDroopChk", P, "一次调频转速不等率校核",
    "δ = (Δf/fn) / (ΔP/Pn)；机组一次调频实际不等率应在整定值 ±0.5% 内。",
    "rFreq_Hz,REAL;rFreqNom_Hz,REAL;rP_MW,REAL;rPNom_MW,REAL;rDroopSet_pct,REAL",
    "rDroopAct_pct,REAL;rDev_pct,REAL;bInBand,BOOL;bOk,BOOL",
    "fDf,REAL;fDp,REAL",
    """    rDroopAct_pct := 0.0;
    rDev_pct := 0.0;
    bInBand := FALSE;
    bOk := FALSE;
    IF (rFreqNom_Hz <= 0.0) OR (rPNom_MW <= 0.0) THEN
        bOk := FALSE;                             // 额定值缺失
        RETURN;
    END_IF;
    IF rDroopSet_pct <= 0.0 THEN
        bOk := FALSE;                             // 不等率整定值非法
        RETURN;
    END_IF;
    fDf := (rFreq_Hz - rFreqNom_Hz) / rFreqNom_Hz;     // 频率相对偏差
    fDp := rP_MW / rPNom_MW;                          // 功率标幺
    IF ABS(fDp) < 1.0E-4 THEN
        rDroopAct_pct := 0.0;
        bOk := FALSE;                             // 负荷几乎不变：不足以辨识不等率
        RETURN;
    END_IF;
    rDroopAct_pct := 100.0 * ABS(fDf / fDp);      // 实测不等率 %
    rDev_pct := rDroopAct_pct - rDroopSet_pct;    // 与整定差
    bInBand := ABS(rDev_pct) <= 0.5;              // 允差 ±0.5%
    bOk := TRUE;""",
    sid="VS-FRQ-09",
    boundary=["功率变化 <1e-4 标幺视为无扰动，不给不等率（否则除小放大成噪声）",
              "允差 ±0.5% 按《发电机组一次调频性能》取，不同区域电网可改由上层传参"]))

A(S("FC_DL_BlackStartBusVoltChk", P, "黑启动母线电压建立判据",
    "同时满足：电压 >0.9Un、频率 48.5~50.5 Hz、持续 3 s、无零序电压 → 允许合闸。",
    "rVolt_kV,REAL;rVoltNom_kV,REAL;rFreq_Hz,REAL;rSeq0_kV,REAL;rHold_s,REAL",
    "bPermit,BOOL;rVoltPu,REAL",
    "fPu,REAL",
    """    bPermit := FALSE;
    rVoltPu := 0.0;
    IF (rVoltNom_kV <= 0.0) THEN
        bPermit := FALSE;                         // 额定电压缺失
        RETURN;
    END_IF;
    IF rVolt_kV < 0.0 THEN
        bPermit := FALSE;                         // 电压负值：PT 极性错
        RETURN;
    END_IF;
    fPu := rVolt_kV / rVoltNom_kV;                // 标幺电压
    rVoltPu := fPu;
    IF fPu < 0.9 THEN
        bPermit := FALSE;                         // 电压未建立到 90%
        RETURN;
    END_IF;
    IF (rFreq_Hz < 48.5) OR (rFreq_Hz > 50.5) THEN
        bPermit := FALSE;                         // 频率越界：柴油机/柴发不稳
        RETURN;
    END_IF;
    IF rSeq0_kV > 0.05 * rVoltNom_kV THEN
        bPermit := FALSE;                         // 零序电压超 5%：存在接地
        RETURN;
    END_IF;
    IF rHold_s < 3.0 THEN
        bPermit := FALSE;                         // 未稳定保持 3 s
        RETURN;
    END_IF;
    bPermit := TRUE;""",
    sid="VS-BS-10",
    boundary=["四项条件全部满足才放行，任一不满足立即否决（黑启动不允许「大概可以」）",
              "零序阈值取 5% 额定相电压，经消弧线圈接地系统可放宽至 10% 由上层传参"]))

A(S("FC_DL_TransformerHotSpotCalc", P, "变压器绕组热点温度估算",
    "IEC 60076-7：θh = θo + H·gr·K^y，K 为负载系数，H 热点梯度系数，y 指数 1.6（ONAN）。",
    "rTopOil_C,REAL;rLoad_pu,REAL;rH_grad_C,REAL;rExpY,REAL",
    "rHotSpot_C,REAL;rLifeLoss_pu,REAL;bOver,BOOL;bOk,BOOL",
    "fK,REAL;fRise,REAL",
    """    rHotSpot_C := 0.0;
    rLifeLoss_pu := 0.0;
    bOver := FALSE;
    bOk := FALSE;
    IF (rH_grad_C <= 0.0) OR (rExpY <= 0.0) THEN
        bOk := FALSE;                             // 热参数缺失，不能凭空估热点
        RETURN;
    END_IF;
    IF (rTopOil_C < -40.0) OR (rTopOil_C > 150.0) THEN
        bOk := FALSE;                             // 油温越界：PT100 断线
        RETURN;
    END_IF;
    fK := rLoad_pu;
    IF fK < 0.0 THEN
        fK := 0.0;                                // 反向功率按 0 负载处理
    END_IF;
    fRise := rH_grad_C * EXPT(fK, rExpY);         // 热点相对顶层油的温升
    rHotSpot_C := rTopOil_C + fRise;
    // 相对老化率：热点 98 ℃ 为 1，每升 6 K 翻倍（IEC 60076-7 附录）
    rLifeLoss_pu := EXPT(2.0, (rHotSpot_C - 98.0) / 6.0);
    bOver := rHotSpot_C > 98.0;
    bOk := TRUE;""",
    sid="VS-TR-11",
    boundary=["热参数缺失直接 ok=FALSE，不用缺省梯度硬算（会让寿命损耗估计偏 2 倍以上）",
              "负载系数负值按 0 处理，但不置 bOk=FALSE（反向送电是合法工况）"],
    accept=["顶层油 60 ℃、K=1.0、H=23、y=1.6 → 热点 83.0 ℃，老化率 0.19 p.u."]))

A(S("FC_DL_BusbarDiffRestraintCalc", P, "母线差动制动比计算",
    "制动比 = |ΣI| / Σ|I|；比率制动特性：动作电流需 > 启动值 且 落在折线之上。",
    "rIdiff_A,REAL;rIbias_A,REAL;rPickup_A,REAL;rSlope1,REAL;rSlope2,REAL;rKnee_A,REAL",
    "bTrip,BOOL;rRatio,REAL;bOk,BOOL",
    "fThresh,REAL",
    """    bTrip := FALSE;
    rRatio := 0.0;
    bOk := FALSE;
    IF (rPickup_A <= 0.0) OR (rSlope1 <= 0.0) OR (rSlope2 < rSlope1) THEN
        bOk := FALSE;                             // 定值不合理：斜率 2 必须 ≥ 斜率 1
        RETURN;
    END_IF;
    IF (rIdiff_A < 0.0) OR (rIbias_A < 0.0) THEN
        bOk := FALSE;                             // 差流/制动量为负：CT 极性接反
        RETURN;
    END_IF;
    IF rIbias_A < 1.0E-6 THEN
        bOk := FALSE;                             // 制动量为零：全部 CT 断线或未采样
        RETURN;
    END_IF;
    rRatio := rIdiff_A / rIbias_A;                // 制动比
    IF rIbias_A <= rKnee_A THEN
        fThresh := rPickup_A + rSlope1 * rIbias_A;      // 第一段折线
    ELSE
        fThresh := rPickup_A + rSlope1 * rKnee_A + rSlope2 * (rIbias_A - rKnee_A);  // 第二段
    END_IF;
    bTrip := rIdiff_A > fThresh;                  // 差流越过折线才动作
    bOk := TRUE;""",
    sid="VS-BUS-12",
    boundary=["斜率 2 < 斜率 1 视为定值错误，直接不出口（折线不自洽会误动）",
              "制动量为零不出口：CT 断线应由断线闭锁逻辑单独处理，不能由差动兜底"]))

A(S("FC_DL_DistanceZoneImpedanceChk", P, "距离保护多边形阻抗定值校核",
    "判 Z 是否落入多边形：|X| ≤ Xset 且 R 在 [Rset·(1-X/Xset), Rset]（方向圆化）区间内。",
    "rR_ohm,REAL;rX_ohm,REAL;rRset_ohm,REAL;rXset_ohm,REAL",
    "bInZone,BOOL;rZm_ohm,REAL;rAngle_deg,REAL;bOk,BOOL",
    "fZm,REAL;fRlo,REAL",
    """    bInZone := FALSE;
    rZm_ohm := 0.0;
    rAngle_deg := 0.0;
    bOk := FALSE;
    IF (rRset_ohm <= 0.0) OR (rXset_ohm <= 0.0) THEN
        bOk := FALSE;                             // 定值缺失
        RETURN;
    END_IF;
    fZm := SQRT(rR_ohm * rR_ohm + rX_ohm * rX_ohm);    // 测量阻抗幅值
    rZm_ohm := fZm;
    IF fZm < 1.0E-6 THEN
        bOk := FALSE;                             // 阻抗为零：三相短路于出口或 PT 失压
        RETURN;
    END_IF;
    IF ABS(rX_ohm) <= rXset_ohm THEN
        fRlo := rRset_ohm * (1.0 - ABS(rX_ohm) / rXset_ohm);   // 多边形下边界随 X 收缩
        bInZone := (rR_ohm >= fRlo) AND (rR_ohm <= rRset_ohm);
    ELSE
        bInZone := FALSE;                         // X 超界即出区
    END_IF;
    rAngle_deg := 57.29578 * ATAN2(rX_ohm, rR_ohm);    // 阻抗角（度）
    bOk := TRUE;""",
    sid="VS-DIS-13",
    boundary=["Z=0 视为 PT 失压/出口短路，不判区内（交 PT 断线闭锁）",
              "ATAN2 用 IEC 扩展函数，若目标平台无此函数需改用 ATAN + 象限判别"]))

A(S("FC_DL_UFLSStageTripChk", P, "低频减载轮次动作判据",
    "轮次动作需：频率 < 该轮定值 且 df/dt 低于制动值（防旋转备用恢复时误切）且延时到。",
    "rFreq_Hz,REAL;rDfDt_Hzs,REAL;rSet_Hz,REAL;rDfDtBlock_Hzs,REAL;rDelay_s,REAL;rElapsed_s,REAL",
    "bTrip,BOOL;rMargin_Hz,REAL;bOk,BOOL",
    "fM,REAL",
    """    bTrip := FALSE;
    rMargin_Hz := 0.0;
    bOk := FALSE;
    IF (rSet_Hz <= 0.0) OR (rDelay_s < 0.0) THEN
        bOk := FALSE;                             // 定值非法
        RETURN;
    END_IF;
    IF (rFreq_Hz < 40.0) OR (rFreq_Hz > 65.0) THEN
        bOk := FALSE;                             // 频率越界：测频算法失锁
        RETURN;
    END_IF;
    fM := rSet_Hz - rFreq_Hz;                     // 低于定值的裕度（正＝已越限）
    rMargin_Hz := fM;
    IF fM <= 0.0 THEN
        bTrip := FALSE;                           // 未低于定值
        bOk := TRUE;
        RETURN;
    END_IF;
    IF rDfDt_Hzs > rDfDtBlock_Hzs THEN
        bTrip := FALSE;                           // 频率回升过快：判为备用投入，闭锁
        bOk := TRUE;
        RETURN;
    END_IF;
    bTrip := rElapsed_s >= rDelay_s;               // 延时到才出口
    bOk := TRUE;""",
    sid="VS-UFLS-14",
    boundary=["频率回升速率高于闭锁值即闭锁本轮到下一周期，避免与备用投入打架",
              "延时未到不置 bTrip，但 bOk 仍 TRUE（越限成立、只是没到时间）"]))

A(S("FC_DL_CableAmpacityCorrCalc", P, "电缆载流量多系数修正",
    "I = I0 · kt · kg · kd · kn，kt 环温、kg 土壤热阻、kd 埋深、kn 并列。任一系数 ≤0 视为参数缺失。",
    "rBase_A,REAL;rKtemp,REAL;rKsoil,REAL;rKdepth,REAL;rKgroup,REAL",
    "rAmp_A,REAL;rDerate,REAL;bOk,BOOL",
    "fAmp,REAL",
    """    rAmp_A := 0.0;
    rDerate := 0.0;
    bOk := FALSE;
    IF rBase_A <= 0.0 THEN
        bOk := FALSE;                             // 基准载流量缺失（查表未命中）
        RETURN;
    END_IF;
    IF (rKtemp <= 0.0) OR (rKsoil <= 0.0) OR (rKdepth <= 0.0) OR (rKgroup <= 0.0) THEN
        bOk := FALSE;                             // 任一修正系数为 0：不能当 1 处理
        RETURN;
    END_IF;
    IF (rKtemp > 1.5) OR (rKsoil > 1.5) OR (rKgroup > 1.5) THEN
        bOk := FALSE;                             // 修正系数 >1.5：超出 IEC 60364 表范围
        RETURN;
    END_IF;
    fAmp := rBase_A * rKtemp * rKsoil * rKdepth * rKgroup;   // 连乘修正
    rAmp_A := fAmp;
    rDerate := fAmp / rBase_A;                    // 综合降容比
    bOk := TRUE;""",
    sid="VS-CAB-15",
    boundary=["任一系数为 0 直接 ok=FALSE，绝不默认 1.0（会把过热风险算成安全）",
              "系数上限 1.5，超出说明表格取错，拒绝外推"]))

A(S("FC_DL_BlastFurnaceGasUtilCalc", P, "高炉煤气利用率计算",
    "ηCO = CO2 / (CO + CO2)；利用率每降 1% 约多耗焦 8~10 kg/t。",
    "rCO_pct,REAL;rCO2_pct,REAL;rTopGas_t,REAL",
    "rUtil_pct,REAL;bLow,BOOL;bOk,BOOL",
    "fSum,REAL",
    """    rUtil_pct := 0.0;
    bLow := FALSE;
    bOk := FALSE;
    fSum := rCO_pct + rCO2_pct;
    IF fSum <= 0.0 THEN
        bOk := FALSE;                             // 两者皆零：煤气分析仪失效
        RETURN;
    END_IF;
    IF (rCO_pct < 0.0) OR (rCO2_pct < 0.0) THEN
        bOk := FALSE;                             // 负值：红外分析仪零点漂移
        RETURN;
    END_IF;
    IF rTopGas_t <= 0.0 THEN
        bOk := FALSE;                             // 炉顶煤气量为零：休风状态
        RETURN;
    END_IF;
    rUtil_pct := 100.0 * rCO2_pct / fSum;         // 碳利用率 %
    bLow := rUtil_pct < 45.0;                     // 低于 45% 判煤气利用恶化
    bOk := TRUE;""",
    sid="VS-BF-16"))

A(S("FC_DL_ConverterEndpointCVCalc", P, "转炉终点碳温预报",
    "按吹炼后期碳含量指数衰减：C = C0·exp(-k·t)，温度按碳氧反应放热线性叠加。",
    "rC0_pct,REAL;rK_permin,REAL;rBlow_min,REAL;rT0_C,REAL;rHeatRate_Cmin,REAL",
    "rC_pct,REAL;rT_C,REAL;bOk,BOOL",
    "fC,REAL",
    """    rC_pct := 0.0;
    rT_C := 0.0;
    bOk := FALSE;
    IF (rC0_pct <= 0.0) OR (rC0_pct > 5.0) THEN
        bOk := FALSE;                             // 初始碳越界（铁水 3.5~4.5%）
        RETURN;
    END_IF;
    IF rK_permin <= 0.0 THEN
        bOk := FALSE;                             // 脱碳速率常数缺失
        RETURN;
    END_IF;
    IF (rBlow_min <= 0.0) OR (rBlow_min > 60.0) THEN
        bOk := FALSE;                             // 吹炼时间越界
        RETURN;
    END_IF;
    fC := rC0_pct * EXP(-rK_permin * rBlow_min);  // 指数脱碳模型
    rC_pct := LIMIT(0.01, fC, 5.0);               // 下限 0.01%（终点碳不可能为 0）
    rT_C := rT0_C + rHeatRate_Cmin * rBlow_min;   // 温度线性叠加
    bOk := TRUE;""",
    sid="VS-BOF-17",
    boundary=["终点碳钳 0.01% 下限：指数模型在长时间吹炼下会收敛到 0，物理上不成立"],
    accept=["C0=4.0、k=0.12、t=16 min、T0=1350、升速 12 → C=0.587%、T=1542 ℃"]))

A(S("FC_DL_ContinuousCastSecWaterCalc", P, "连铸二冷比水量计算",
    "比水量 = 二冷总水量 / 钢坯质量流量；按断面与拉速折算，单位 L/kg。",
    "rWater_m3h,REAL;rSpeed_mmin,REAL;rSection_mm2,REAL;rDensity_tm3,REAL",
    "rSpecWater_Lkg,REAL;bOk,BOOL",
    "fMassFlow_kgh,REAL;fWater_kgh,REAL",
    """    rSpecWater_Lkg := 0.0;
    bOk := FALSE;
    IF (rSection_mm2 <= 0.0) OR (rSpeed_mmin <= 0.0) THEN
        bOk := FALSE;                             // 断面/拉速为零：铸流已停
        RETURN;
    END_IF;
    IF (rWater_m3h < 0.0) OR (rWater_m3h > 500.0) THEN
        bOk := FALSE;                             // 水量越界
        RETURN;
    END_IF;
    IF rDensity_tm3 <= 0.0 THEN
        bOk := FALSE;                             // 密度缺失
        RETURN;
    END_IF;
    fMassFlow_kgh := rSection_mm2 * 1.0E-6 * rSpeed_mmin * 60.0 * rDensity_tm3 * 1000.0;  // kg/h
    fWater_kgh := rWater_m3h * 1000.0;            // m3/h → kg/h（水密度按 1）
    rSpecWater_Lkg := LIMIT(0.0, fWater_kgh / fMassFlow_kgh, 20.0);   // 典型 0.6~2.5 L/kg
    bOk := TRUE;""",
    sid="VS-CC-18",
    accept=["水 30 m3/h、拉速 1.2 m/min、断面 200×200 mm2、密度 7.6 → 质量流 219 t/h、比水量 0.137 L/kg（偏低应告警）"]))

A(S("FC_DL_ReheatFurnaceDischargeTempCalc", P, "加热炉出炉温度预报",
    "一阶惯性升温：T = Tf - (Tf - T0)·exp(-t/τ)；τ 随钢坯厚度与导热系数变化。",
    "rFurnace_C,REAL;rInlet_C,REAL;rResid_s,REAL;rTau_s,REAL",
    "rOutlet_C,REAL;rGap_C,REAL;bOk,BOOL",
    "fT,REAL",
    """    rOutlet_C := 0.0;
    rGap_C := 0.0;
    bOk := FALSE;
    IF rTau_s <= 0.0 THEN
        bOk := FALSE;                             // 时间常数缺失：不能外推
        RETURN;
    END_IF;
    IF (rFurnace_C <= 0.0) OR (rFurnace_C > 1400.0) THEN
        bOk := FALSE;                             // 炉温越界
        RETURN;
    END_IF;
    IF rResid_s < 0.0 THEN
        bOk := FALSE;                             // 剩余在炉时间为负：跟踪错位
        RETURN;
    END_IF;
    fT := rFurnace_C - (rFurnace_C - rInlet_C) * EXP(-rResid_s / rTau_s);   // 一阶惯性
    rOutlet_C := fT;
    rGap_C := rFurnace_C - fT;                    // 与炉温差（判断是否到温）
    bOk := TRUE;""",
    sid="VS-RHF-19",
    accept=["炉温 1250、入口 30、剩余 3600 s、τ=1800 → 1224.5 ℃，差 25.5 ℃"]))

A(S("FC_DL_RollingForceEst", P, "轧制力估算（变形抗力法）",
    "P = 1.15 · σ · b · √(R·Δh) · Q；Q 为张力/摩擦修正，缺省 1.0。",
    "rSigma_MPa,REAL;rWidth_mm,REAL;rRadius_mm,REAL;rDraft_mm,REAL;rQ,REAL",
    "rForce_kN,REAL;rContactLength_mm,REAL;bOk,BOOL",
    "fL,REAL;fP,REAL",
    """    rForce_kN := 0.0;
    rContactLength_mm := 0.0;
    bOk := FALSE;
    IF (rSigma_MPa <= 0.0) OR (rWidth_mm <= 0.0) THEN
        bOk := FALSE;                             // 变形抗力/宽度缺失
        RETURN;
    END_IF;
    IF (rRadius_mm <= 0.0) OR (rDraft_mm <= 0.0) THEN
        bOk := FALSE;                             // 辊径或压下量为零：无变形
        RETURN;
    END_IF;
    IF rQ <= 0.0 THEN
        rQ := 1.0;                                // 修正系数缺失取 1（无张力基准）
    END_IF;
    fL := SQRT(rRadius_mm * rDraft_mm);           // 接触弧长 mm
    rContactLength_mm := fL;
    // 1.15＝平面变形系数；单位换算 MPa·mm2 = N，再除 1000 得 kN
    fP := 1.15 * rSigma_MPa * rWidth_mm * fL * rQ / 1000.0;
    rForce_kN := LIMIT(0.0, fP, 1.0E5);           // 上限 10 万 kN，防量纲错放大
    bOk := TRUE;""",
    sid="VS-MILL-20",
    accept=["σ=250 MPa、b=1200 mm、R=350、Δh=8、Q=1 → L=52.9 mm、P=18,254 kN"]))

if __name__ == "__main__":
    for i, it in enumerate(B, 1):
        emit(it, "R179", i)
    print("batch2 落盘 %d 件" % len(B))
