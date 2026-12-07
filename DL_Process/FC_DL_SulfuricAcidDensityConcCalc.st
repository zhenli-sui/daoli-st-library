(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfuricAcidDensityConcCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 硫酸浓度 - 密度 - 冰点三元换算，以 20 degC 为密度基准。
 *                         ① 浓度 —— 现场密度计测得的是工况温度下的密度，必须先折算到
 *                            20 degC 基准密度再查线性斜率，否则夏季与冬季读数会系统性
 *                            偏差 2 ~ 6 个百分点，直接影响成品酸定级；
 *                         ② 冰点 —— 高浓度硫酸在低温下会析出结晶堵塞管道与泵入口，
 *                            冰点出口供伴热联锁判据使用。
 *                         模式选择：常规工况取 0.60 kg/m3/K 温度系数；深冷工况（吸收塔
 *                         循环酸低于 5 degC）取 0.45 kg/m3/K 的冷态系数，避免外推过冲。
 * 入参表 (Inputs)       : fDensity 工况温度下密度 [kg/m3] 典型 1819.28
 *                         fTemp    酸温 [degC] 典型 20.0
 *                         eMode    折算模式 [-] 典型 eSulfConcStd
 * 出参表 (Outputs)      : fConcPct 20 degC 基准质量分数 [%] ｜ fFreezeC 冰点 [degC] ｜ bValid
 * 单位 (Units)          : 密度 [kg/m3] ｜ 温度 [degC] ｜ 浓度 [%] ｜ 温度系数 [kg/m3/K]
 * 手算算例 (Example)    : 模式 eSulfConcStd（温度系数 0.60 kg/m3/K），基准温度 20.0 degC，
 *                         斜率 DL_SAC_DENS_SLOPE = 8.3600 kg/m3 每百分点
 *                         ① 工况 fDensity = 1819.28，fTemp = 20.0
 *                            → 基准密度 = 1819.28 + 0.60 x (20.0 - 20.0) = 1819.2800
 *                         ② 浓度 = (1819.2800 - 1000.0) / 8.3600 = 819.2800 / 8.3600
 *                            = 98.0000 %
 *                         ③ 冰点 = 0.90 x 98.0000 - 89.0 = 88.2000 - 89.0 = -0.8000 degC
 *                         ④ 冷态模式 fTemp = 0.0：基准密度 = 1819.28 + 0.45 x (0.0 - 20.0)
 *                            = 1819.28 - 9.0 = 1810.2800
 *                            → 浓度 = 810.2800 / 8.3600 = 96.9234 %
 *                            → 冰点 = 0.90 x 96.9234 - 89.0 = 87.2311 - 89.0 = -1.7689 degC
 *                         （斜率 8.3600 的标定依据：100 % 硫酸 20 degC 密度 1836.0 kg/m3，
 *                          (1836.0 - 1000.0) / 100.0 = 8.3600，量纲自洽）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 密度脱离 1000 ~ 1900 kg/m3 /
 *                         模式枚举非法任一成立即 bValid = FALSE，两出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 2 标量入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R6 枚举用 CASE 且带 ELSE 兜底并置域闸；R22 出口只在末尾单点写；
 *                         R4 除数为字面常量 8.3600，无动态零分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 5/10
 *============================================================================*)
TYPE E_DL_SulfConcMode :
(
    eSulfConcStd  := 0,   // 常规工况温度系数 0.60 kg/m3/K / Standard temperature coefficient
    eSulfConcCold := 1    // 深冷工况温度系数 0.45 kg/m3/K / Cold service temperature coefficient
);
END_TYPE

FUNCTION FC_DL_SulfuricAcidDensityConcCalc : BOOL
VAR_INPUT
    fDensity : LREAL;              // 工况温度下密度 [kg/m3] / Measured density at service temperature
    fTemp    : LREAL;              // 酸温 [degC] / Acid temperature [degC]
    eMode    : E_DL_SulfConcMode;  // 折算模式 [-] / Reduction mode
END_VAR
VAR_OUTPUT
    fConcPct  : LREAL;   // 20 degC 基准质量分数 [%] / Mass fraction referred to 20 degC [percent]
    fFreezeC  : LREAL;   // 冰点 [degC] / Freezing point [degC]
    bValid    : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fCoef    : LREAL := 0.0;  // 温度系数 [kg/m3/K] / Temperature coefficient [kg per m3 and K]
    _fRho20   : LREAL := 0.0;  // 20 degC 基准密度 [kg/m3] / Density referred to 20 degC [kg per m3]
    _fConc    : LREAL := 0.0;  // 浓度意图 [%] / Concentration intent [percent]
    _fFreeze  : LREAL := 0.0;  // 冰点意图 [degC] / Freezing point intent [degC]
    _bModeOk  : BOOL := FALSE; // 模式合法性 [-] / Mode legality flag
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_SAC_T_REF      : LREAL := 20.0;    // 密度基准温度 [degC] / Density reference temperature
    DL_SAC_COEF_STD   : LREAL := 0.60;    // 常规温度系数 [kg/m3/K] / Standard temperature coefficient
    DL_SAC_COEF_COLD  : LREAL := 0.45;    // 深冷温度系数 [kg/m3/K] / Cold service temperature coefficient
    DL_SAC_DENS_BASE  : LREAL := 1000.0;  // 密度换算基点 [kg/m3] / Density base offset [kg per m3]
    DL_SAC_DENS_SLOPE : LREAL := 8.3600;  // 每百分点浓度对应密度 [kg/m3] / Density per percent
    DL_SAC_FRZ_GAIN   : LREAL := 0.90;    // 冰点斜率 [degC/%] / Freezing point gain [degC per percent]
    DL_SAC_FRZ_OFF    : LREAL := 89.0;    // 冰点截距 [%] / Freezing point intercept [percent]
    DL_SAC_DENS_MIN   : LREAL := 1000.0;  // 密度量程下限 [kg/m3] / Density range floor
    DL_SAC_DENS_MAX   : LREAL := 1900.0;  // 密度量程上限 [kg/m3] / Density range ceiling
    DL_SAC_T_MIN      : LREAL := -20.0;   // 温度量程下限 [degC] / Temperature range floor
    DL_SAC_T_MAX      : LREAL := 120.0;   // 温度量程上限 [degC] / Temperature range ceiling
    DL_SAC_C_MIN      : LREAL := 0.0;     // 浓度量程下限 [%] / Concentration range floor
    DL_SAC_C_MAX      : LREAL := 100.0;   // 浓度量程上限 [%] / Concentration range ceiling
END_VAR

(*--- 段 0｜出口预置安全值：浓度不可信不得进成品定级与伴热联锁（R19） ---*)
fConcPct := 0.0;    // 浓度安全值 [%] / Safe concentration value
fFreezeC := 0.0;    // 冰点安全值 [degC] / Safe freezing point
bValid   := FALSE;  // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fDensity <> fDensity) OR ((fDensity - fDensity) <> (fDensity - fDensity)) THEN _bFin := FALSE; END_IF
IF (fTemp <> fTemp) OR ((fTemp - fTemp) <> (fTemp - fTemp)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：密度与温度必须落在密度计/热电阻量程内 ---*)
_bDom := TRUE;
IF (fDensity < DL_SAC_DENS_MIN) OR (fDensity > DL_SAC_DENS_MAX) THEN _bDom := FALSE; END_IF
IF (fTemp < DL_SAC_T_MIN) OR (fTemp > DL_SAC_T_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜模式选择：CASE 全覆盖两个合法模式，ELSE 拦截非法枚举并置域闸（R6） ---*)
_bModeOk := TRUE;
_fCoef   := DL_SAC_COEF_STD;
CASE eMode OF
    E_DL_SulfConcMode.eSulfConcStd :
        _fCoef := DL_SAC_COEF_STD;    // 常规工况系数 [kg/m3/K] / Standard coefficient
    E_DL_SulfConcMode.eSulfConcCold :
        _fCoef := DL_SAC_COEF_COLD;   // 深冷工况系数 [kg/m3/K] / Cold service coefficient
ELSE
    _fCoef   := DL_SAC_COEF_STD;      // 非法模式回默认常量，不沿用上一拍值（R117）
    _bModeOk := FALSE;                // 非法枚举置失败，走安全出口
END_CASE

(*--- 段 4｜意图计算：温度折算 -> 浓度 -> 冰点，全部算完再裁决（R22） ---*)
_fRho20  := fDensity + _fCoef * (fTemp - DL_SAC_T_REF);
_fConc   := (_fRho20 - DL_SAC_DENS_BASE) / DL_SAC_DENS_SLOPE;   // 除数常量 8.3600
_fConc   := LIMIT(DL_SAC_C_MIN, _fConc, DL_SAC_C_MAX);
_fFreeze := DL_SAC_FRZ_GAIN * _fConc - DL_SAC_FRZ_OFF;

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fCoef <> _fCoef) OR ((_fCoef - _fCoef) <> (_fCoef - _fCoef)) THEN _bMid := FALSE; END_IF
IF (_fRho20 <> _fRho20) OR ((_fRho20 - _fRho20) <> (_fRho20 - _fRho20)) THEN _bMid := FALSE; END_IF
IF (_fConc <> _fConc) OR ((_fConc - _fConc) <> (_fConc - _fConc)) THEN _bMid := FALSE; END_IF
IF (_fFreeze <> _fFreeze) OR ((_fFreeze - _fFreeze) <> (_fFreeze - _fFreeze)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fConc <> _fConc) OR ((_fConc - _fConc) <> (_fConc - _fConc)) THEN _bOut := FALSE; END_IF
IF (_fFreeze <> _fFreeze) OR ((_fFreeze - _fFreeze) <> (_fFreeze - _fFreeze)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bModeOk AND _bMid AND _bOut THEN
    fConcPct := LIMIT(DL_SAC_C_MIN, _fConc, DL_SAC_C_MAX);    // 浓度限幅下发
    fFreezeC := _fFreeze;                                     // 冰点真值下发（可为负）
    bValid   := TRUE;                                         // 本拍结果可信
    FC_DL_SulfuricAcidDensityConcCalc := TRUE;                // 返回值同步置 TRUE
ELSE
    fConcPct := 0.0;    // 故障安全值：浓度报零，不参与定级 [%] / Fail-safe zero
    fFreezeC := 0.0;    // 故障安全值：冰点报零，伴热按保守侧投用 [degC] / Fail-safe zero
    bValid   := FALSE;  // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_SulfuricAcidDensityConcCalc := FALSE;               // 返回值同步置 FALSE
END_IF;
END_FUNCTION
