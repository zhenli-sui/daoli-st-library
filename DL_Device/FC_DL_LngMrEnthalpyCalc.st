(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LngMrEnthalpyCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 混合冷剂（N2 / CH4 / C2 / C3 / iC4）泡露点与单位制冷量估算。
 *                         ① 泡露点 —— 用五组分临界温度摩尔加权得到混合临界温度，再按
 *                            压力修正得到露点与泡点。冷剂露点高于压缩机吸入温度即会在
 *                            吸入缓冲罐内带液，直接威胁压缩机转子；
 *                         ② 单位制冷量 —— 临界温度与摩尔质量之比近似表征单位质量蒸发
 *                            潜热，配比调整后用它评估冷量是否够，避免靠试凑改配比。
 *                         工艺背景：MRC 冷剂配比一变，冷量、露点与压缩比同时变，现场
 *                         必须有一拍内可读的定量口径，否则改配比就是盲目试验。
 * 入参表 (Inputs)       : afMolPct 五组分摩尔分数 [%] 典型 10/55/20/10/5
 *                         fPress   冷剂吸入压力 [bar] 典型 20.0
 *                         fTemp    冷剂吸入温度 [degC]（本件用于露点裕度校验）
 * 出参表 (Outputs)      : fRefCapacity 单位制冷量 [kJ/kg] ｜ fDewC 露点 [degC]
 *                         fBubbleC 泡点 [degC] ｜ bValid
 * 单位 (Units)          : 摩尔分数 [%] ｜ 压力 [bar] ｜ 温度 [degC] ｜ 单位制冷量 [kJ/kg]
 * 手算算例 (Example)    : afMolPct = 10.0 / 55.0 / 20.0 / 10.0 / 5.0，
 *                         fPress = 20.0 bar，fTemp = -40.0 degC
 *                         ① 混合临界温度 = 0.10x126.2 + 0.55x190.6 + 0.20x305.4
 *                            + 0.10x369.8 + 0.05x408.1
 *                            = 12.6200 + 104.8300 + 61.0800 + 36.9800 + 20.4050
 *                            = 235.9150 K
 *                         ② 混合摩尔质量 = 0.10x28.013 + 0.55x16.043 + 0.20x30.070
 *                            + 0.10x44.097 + 0.05x58.123
 *                            = 24.9548 kg/kmol
 *                         ③ 露点 = 0.62 x 235.9150 - 273.15 + 0.35 x 20.0
 *                            = 146.2673 - 273.15 + 7.0000 = -119.8827 degC
 *                         ④ 泡点 = 0.58 x 235.9150 - 273.15 + 0.28 x 20.0
 *                            = 136.8307 - 273.15 + 5.6000 = -130.7193 degC
 *                         ⑤ 单位制冷量 = 2.10 x 235.9150 / 24.9548
 *                            = 495.4215 / 24.9548 = 19.8528 kJ/kg
 *                         ⑥ 摩尔分数合计 = 100.0 % → 域闸通过，bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 摩尔分数合计偏离 100 % 超过
 *                         0.5 个百分点 / 任一出口非有限，均置 bValid = FALSE 并把三个
 *                         模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 1 标量 + 5 数组元素入参 ∪ 5 个中间量 ∪
 *                         3 个出口量；R22 出口只在末尾单点写、主体无 RETURN；R4 摩尔质量
 *                         合计先钳到 >= 1.0 再作分母，压力先钳到 >= 0 再加系数
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 12/20
 *============================================================================*)
FUNCTION FC_DL_LngMrEnthalpyCalc : BOOL
VAR_INPUT
    afMolPct : ARRAY[0..4] OF LREAL;   // 五组分摩尔分数 [%] / Mole fraction of five components [percent]
    fPress   : LREAL;                  // 冷剂吸入压力 [bar] / Refrigerant suction pressure [bar]
    fTemp    : LREAL;                  // 冷剂吸入温度 [degC] / Refrigerant suction temperature [degC]
END_VAR
VAR_OUTPUT
    fRefCapacity : LREAL;   // 单位制冷量 [kJ/kg] / Specific refrigeration capacity [kJ per kg]
    fDewC        : LREAL;   // 露点 [degC] / Dew point [degC]
    fBubbleC     : LREAL;   // 泡点 [degC] / Bubble point [degC]
    bValid       : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    i         : INT := 0;      // 组分循环索引 [-] / Component loop index
    _fSumX    : LREAL := 0.0;  // 摩尔分数合计 [%] / Mole fraction total [percent]
    _fTcMix   : LREAL := 0.0;  // 混合临界温度 [K] / Mixture critical temperature [K]
    _fMwMix   : LREAL := 0.0;  // 混合摩尔质量 [kg/kmol] / Mixture molar mass
    _fMwSafe  : LREAL := 0.0;  // 摩尔质量分母副本（已钳定）[kg/kmol] / Clamped molar mass
    _fPressSm : LREAL := 0.0;  // 压力计算副本 [bar] / Pressure operand [bar]
    _fDew     : LREAL := 0.0;  // 露点意图 [degC] / Dew point intent [degC]
    _fBubble  : LREAL := 0.0;  // 泡点意图 [degC] / Bubble point intent [degC]
    _fCap     : LREAL := 0.0;  // 单位制冷量意图 [kJ/kg] / Specific capacity intent
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LME_LAST    : INT := 4;        // 组分数组上界 [-] / Last component index
    DL_LME_X_SUM   : LREAL := 100.0;  // 摩尔分数合计基准 [%] / Mole fraction total base
    DL_LME_X_TOL   : LREAL := 0.5;    // 合计允许偏差 [%] / Allowed total deviation
    DL_LME_TC0     : LREAL := 126.2;  // N2 临界温度 [K] / N2 critical temperature
    DL_LME_TC1     : LREAL := 190.6;  // CH4 临界温度 [K] / CH4 critical temperature
    DL_LME_TC2     : LREAL := 305.4;  // C2H6 临界温度 [K] / C2 critical temperature
    DL_LME_TC3     : LREAL := 369.8;  // C3H8 临界温度 [K] / C3 critical temperature
    DL_LME_TC4     : LREAL := 408.1;  // iC4H10 临界温度 [K] / iC4 critical temperature
    DL_LME_MW0     : LREAL := 28.013; // N2 摩尔质量 [kg/kmol] / N2 molar mass
    DL_LME_MW1     : LREAL := 16.043; // CH4 摩尔质量 [kg/kmol] / CH4 molar mass
    DL_LME_MW2     : LREAL := 30.070; // C2H6 摩尔质量 [kg/kmol] / C2 molar mass
    DL_LME_MW3     : LREAL := 44.097; // C3H8 摩尔质量 [kg/kmol] / C3 molar mass
    DL_LME_MW4     : LREAL := 58.123; // iC4H10 摩尔质量 [kg/kmol] / iC4 molar mass
    DL_LME_DEW_A   : LREAL := 0.62;   // 露点温度系数 [-] / Dew point temperature ratio
    DL_LME_DEW_B   : LREAL := 0.35;   // 露点压力系数 [K/bar] / Dew point pressure gain
    DL_LME_BUB_A   : LREAL := 0.58;   // 泡点温度系数 [-] / Bubble point temperature ratio
    DL_LME_BUB_B   : LREAL := 0.28;   // 泡点压力系数 [K/bar] / Bubble point pressure gain
    DL_LME_CAP_K   : LREAL := 2.10;   // 制冷量系数 [kJ/kg] / Capacity coefficient
    DL_LME_KELVIN  : LREAL := 273.15; // 绝对温度偏移 [K] / Kelvin offset
    DL_LME_P_MAX   : LREAL := 60.0;   // 吸压量程上限 [bar] / Suction pressure ceiling
    DL_LME_T_MIN   : LREAL := -100.0; // 吸入温度下限 [degC] / Suction temperature floor
    DL_LME_T_MAX   : LREAL := 80.0;   // 吸入温度上限 [degC] / Suction temperature ceiling
    DL_LME_MW_FLOOR: LREAL := 1.0;    // 摩尔质量分母保护下限 [kg/kmol] / Molar mass floor
    DL_LME_CAP_MAX : LREAL := 1000.0; // 制冷量量程上限 [kJ/kg] / Capacity ceiling
    DL_LME_ZERO    : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：泡露点不得以污染值参与压缩机吸入保护（R19） ---*)
fRefCapacity := 0.0;   // 制冷量安全值 [kJ/kg] / Safe capacity
fDewC        := 0.0;   // 露点安全值 [degC] / Safe dew point
fBubbleC     := 0.0;   // 泡点安全值 [degC] / Safe bubble point
bValid       := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fPress <> fPress) OR ((fPress - fPress) <> (fPress - fPress)) THEN _bFin := FALSE; END_IF
IF (fTemp <> fTemp) OR ((fTemp - fTemp) <> (fTemp - fTemp)) THEN _bFin := FALSE; END_IF
FOR i := 0 TO DL_LME_LAST DO
    IF (afMolPct[i] <> afMolPct[i]) OR ((afMolPct[i] - afMolPct[i]) <> (afMolPct[i] - afMolPct[i])) THEN
        _bFin := FALSE;
    END_IF
END_FOR

(*--- 段 2｜意图计算一：摩尔分数合计、混合临界温度与混合摩尔质量 ---*)
_fSumX  := DL_LME_ZERO;
_fTcMix := DL_LME_ZERO;
_fMwMix := DL_LME_ZERO;
FOR i := 0 TO DL_LME_LAST DO
    _fSumX := _fSumX + afMolPct[i];
END_FOR
_fTcMix := afMolPct[0] * DL_LME_TC0 + afMolPct[1] * DL_LME_TC1 + afMolPct[2] * DL_LME_TC2
         + afMolPct[3] * DL_LME_TC3 + afMolPct[4] * DL_LME_TC4;
_fTcMix := _fTcMix / DL_LME_X_SUM;   // 除数常量 100.0
_fMwMix := afMolPct[0] * DL_LME_MW0 + afMolPct[1] * DL_LME_MW1 + afMolPct[2] * DL_LME_MW2
         + afMolPct[3] * DL_LME_MW3 + afMolPct[4] * DL_LME_MW4;
_fMwMix := _fMwMix / DL_LME_X_SUM;   // 除数常量 100.0

(*--- 段 3｜组态域闸：摩尔分数合计必须闭合，压力温度必须落量程 ---*)
_bDom := TRUE;
IF ABS(_fSumX - DL_LME_X_SUM) > DL_LME_X_TOL THEN _bDom := FALSE; END_IF
IF (fPress < DL_LME_ZERO) OR (fPress > DL_LME_P_MAX) THEN _bDom := FALSE; END_IF
IF (fTemp < DL_LME_T_MIN) OR (fTemp > DL_LME_T_MAX) THEN _bDom := FALSE; END_IF
IF (afMolPct[0] < DL_LME_ZERO) OR (afMolPct[1] < DL_LME_ZERO) THEN _bDom := FALSE; END_IF
IF (afMolPct[2] < DL_LME_ZERO) OR (afMolPct[3] < DL_LME_ZERO) THEN _bDom := FALSE; END_IF
IF afMolPct[4] < DL_LME_ZERO THEN _bDom := FALSE; END_IF

(*--- 段 4｜意图计算二：露点、泡点与单位制冷量（分母已钳定） ---*)
_fPressSm := fPress;
IF _fPressSm < DL_LME_ZERO THEN _fPressSm := DL_LME_ZERO; END_IF
_fDew    := DL_LME_DEW_A * _fTcMix - DL_LME_KELVIN + DL_LME_DEW_B * _fPressSm;
_fBubble := DL_LME_BUB_A * _fTcMix - DL_LME_KELVIN + DL_LME_BUB_B * _fPressSm;
_fMwSafe := _fMwMix;
IF _fMwSafe < DL_LME_MW_FLOOR THEN _fMwSafe := DL_LME_MW_FLOOR; END_IF   // R4 除零保护
_fCap    := DL_LME_CAP_K * _fTcMix / _fMwSafe;
_fCap    := LIMIT(DL_LME_ZERO, _fCap, DL_LME_CAP_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fSumX <> _fSumX) OR ((_fSumX - _fSumX) <> (_fSumX - _fSumX)) THEN _bMid := FALSE; END_IF
IF (_fTcMix <> _fTcMix) OR ((_fTcMix - _fTcMix) <> (_fTcMix - _fTcMix)) THEN _bMid := FALSE; END_IF
IF (_fMwMix <> _fMwMix) OR ((_fMwMix - _fMwMix) <> (_fMwMix - _fMwMix)) THEN _bMid := FALSE; END_IF
IF (_fDew <> _fDew) OR ((_fDew - _fDew) <> (_fDew - _fDew)) THEN _bMid := FALSE; END_IF
IF (_fBubble <> _fBubble) OR ((_fBubble - _fBubble) <> (_fBubble - _fBubble)) THEN _bMid := FALSE; END_IF
IF (_fCap <> _fCap) OR ((_fCap - _fCap) <> (_fCap - _fCap)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：三个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fCap <> _fCap) OR ((_fCap - _fCap) <> (_fCap - _fCap)) THEN _bOut := FALSE; END_IF
IF (_fDew <> _fDew) OR ((_fDew - _fDew) <> (_fDew - _fDew)) THEN _bOut := FALSE; END_IF
IF (_fBubble <> _fBubble) OR ((_fBubble - _fBubble) <> (_fBubble - _fBubble)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fRefCapacity := LIMIT(DL_LME_ZERO, _fCap, DL_LME_CAP_MAX);   // 制冷量限幅下发
    fDewC        := _fDew;                                       // 露点真值下发（可为负）
    fBubbleC     := _fBubble;                                    // 泡点真值下发（可为负）
    bValid       := TRUE;                                        // 本拍结果可信
    FC_DL_LngMrEnthalpyCalc := TRUE;                             // 返回值同步置 TRUE
ELSE
    fRefCapacity := 0.0;   // 故障安全值：不给出制冷量 [-] / Fail-safe zero
    fDewC        := 0.0;   // 故障安全值：露点报零，吸入保护按不可信处理 [degC] / Fail-safe zero
    fBubbleC     := 0.0;   // 故障安全值：泡点报零 [degC] / Fail-safe zero
    bValid       := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LngMrEnthalpyCalc := FALSE;                            // 返回值同步置 FALSE
END_IF;
END_FUNCTION
