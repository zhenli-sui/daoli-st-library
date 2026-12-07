(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LngStratificationIndexCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 储罐分层与翻滚判据核算。两出口：
 *                         ① 分层指数 —— 四层密度极差乘以平均层高的量纲积 [kg/m2]，再乘
 *                            热流放大因子。分层指数越大，说明上层轻液与下层重液之间的
 *                            密度势能越大，一旦被热流击穿就整罐翻滚；
 *                         ② 翻滚风险位 —— 分层指数越过判据线即置 TRUE，供储罐区报警与
 *                            强制循环（LNG 倒罐）联锁使用。
 *                         工艺背景：LNG 储罐分层后，罐底漏热使下层先变轻，趋近上层密度时
 *                         会发生数十秒内大量蒸发（翻滚，rollover），罐压可在分钟内翻倍
 *                         并顶开安全阀。故必须用密度差 x 层高做连续量化，不能只看单点
 *                         密度报警。
 * 入参表 (Inputs)       : afDensity 四层 LNG 密度 [kg/m3] 典型 470/472/475/477
 *                         afLayerH  四层液层高度 [m] 典型 8.0/8.0/8.0/8.0
 *                         fHeatIn   罐底漏热流 [kW] 典型 15.0
 * 出参表 (Outputs)      : fStratIndex 分层指数 [kg/m2] ｜ bRolloverRisk 翻滚风险 [-] ｜ bValid
 * 单位 (Units)          : 密度 [kg/m3] ｜ 层高 [m] ｜ 热流 [kW] ｜ 指数 [kg/m2]
 * 手算算例 (Example)    : afDensity = 470.0 / 472.0 / 475.0 / 477.0 kg/m3，
 *                         afLayerH = 8.0 / 8.0 / 8.0 / 8.0 m，fHeatIn = 15.0 kW
 *                         常数：热流参考 50.0 kW，判据线 50.0 kg/m2
 *                         ① 最大密度 = 477.0，最小密度 = 470.0
 *                         ② 密度极差 = 477.0 - 470.0 = 7.0000 kg/m3
 *                         ③ 层高合计 = 8.0 + 8.0 + 8.0 + 8.0 = 32.0000 m
 *                         ④ 平均层高 = 32.0 / 4.0 = 8.0000 m
 *                         ⑤ 热流放大因子 = 1.0 + 15.0 / 50.0 = 1.3000
 *                         ⑥ 分层指数 = 7.0 x 8.0 x 1.3 = 72.8000 kg/m2
 *                         ⑦ 72.8 >= 50.0 → bRolloverRisk = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 层高合计过小（< 0.4 m）
 *                         或密度脱离 400 ~ 550 kg/m3 / 出口非有限，均置 bValid = FALSE
 *                         且 fStratIndex 改写安全值 0.0、bRolloverRisk 置 TRUE（风险位
 *                         取保守侧，宁可误报警也不压报）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 8 个数组元素 + 1 标量入参 ∪ 5 个中间量 ∪
 *                         1 个出口量；R22 出口只在末尾单点写、主体无 RETURN；R4 平均
 *                         层高的除数取元素个数常量 4.0，热流参考为常量 50.0
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 18/20
 *============================================================================*)
FUNCTION FC_DL_LngStratificationIndexCalc : BOOL
VAR_INPUT
    afDensity : ARRAY[0..3] OF LREAL;   // 四层 LNG 密度 [kg/m3] / LNG density of four layers [kg per m3]
    afLayerH  : ARRAY[0..3] OF LREAL;   // 四层液层高度 [m] / Liquid layer height [m]
    fHeatIn   : LREAL;                  // 罐底漏热流 [kW] / Bottom heat ingress [kW]
END_VAR
VAR_OUTPUT
    fStratIndex    : LREAL;   // 分层指数 [kg/m2] / Stratification index [kg per m2]
    bRolloverRisk  : BOOL;    // 翻滚风险 [-] / Rollover risk flag
    bValid         : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    i         : INT := 0;      // 液层循环索引 [-] / Layer loop index
    _fDmax    : LREAL := 0.0;  // 最大密度 [kg/m3] / Maximum density [kg per m3]
    _fDmin    : LREAL := 0.0;  // 最小密度 [kg/m3] / Minimum density [kg per m3]
    _fDRho    : LREAL := 0.0;  // 密度极差 [kg/m3] / Density spread [kg per m3]
    _fHsum    : LREAL := 0.0;  // 层高合计 [m] / Sum of layer heights [m]
    _fHavg    : LREAL := 0.0;  // 平均层高 [m] / Mean layer height [m]
    _fGain    : LREAL := 0.0;  // 热流放大因子 [-] / Heat ingress gain factor
    _fIndex   : LREAL := 0.0;  // 分层指数意图 [kg/m2] / Stratification index intent
    _bRisk    : BOOL := FALSE; // 翻滚风险意图 [-] / Rollover risk intent
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LSI_LAST     : INT := 3;        // 液层数组上界 [-] / Last layer index
    DL_LSI_CNT      : LREAL := 4.0;    // 液层个数（常量除数）[-] / Layer count divisor
    DL_LSI_HEAT_REF : LREAL := 50.0;   // 热流参考值 [kW] / Heat ingress reference [kW]
    DL_LSI_LIMIT    : LREAL := 50.0;   // 翻滚判据线 [kg/m2] / Rollover threshold
    DL_LSI_H_MIN    : LREAL := 0.4;    // 层高合计下限 [m] / Layer height total floor
    DL_LSI_H_MAX    : LREAL := 40.0;   // 层高合计上限 [m] / Layer height total ceiling
    DL_LSI_D_MIN    : LREAL := 400.0;  // 密度量程下限 [kg/m3] / Density range floor
    DL_LSI_D_MAX    : LREAL := 550.0;  // 密度量程上限 [kg/m3] / Density range ceiling
    DL_LSI_Q_MIN    : LREAL := 0.0;    // 热流量程下限 [kW] / Heat ingress floor
    DL_LSI_Q_MAX    : LREAL := 500.0;  // 热流量程上限 [kW] / Heat ingress ceiling
    DL_LSI_IDX_MAX  : LREAL := 4000.0; // 指数量程上限 [kg/m2] / Index range ceiling
    DL_LSI_ZERO     : LREAL := 0.0;    // 零基准 [-] / Zero base
    DL_LSI_ONE      : LREAL := 1.0;    // 单位基准 [-] / Unity base
END_VAR

(*--- 段 0｜出口预置安全值：分层指数不得以污染值参与倒罐联锁（R19） ---*)
fStratIndex   := 0.0;   // 指数安全值 [kg/m2] / Safe index value
bRolloverRisk := TRUE;  // 风险位取保守侧：不可信即报警 / Conservative risk flag
bValid        := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：数组元素与标量全部双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fHeatIn <> fHeatIn) OR ((fHeatIn - fHeatIn) <> (fHeatIn - fHeatIn)) THEN _bFin := FALSE; END_IF
FOR i := 0 TO DL_LSI_LAST DO
    IF (afDensity[i] <> afDensity[i]) OR ((afDensity[i] - afDensity[i]) <> (afDensity[i] - afDensity[i])) THEN
        _bFin := FALSE;
    END_IF
    IF (afLayerH[i] <> afLayerH[i]) OR ((afLayerH[i] - afLayerH[i]) <> (afLayerH[i] - afLayerH[i])) THEN
        _bFin := FALSE;
    END_IF
END_FOR

(*--- 段 2｜意图计算一：密度极差与层高合计（初值取常量，不从数组起算，R127） ---*)
_fDmax := DL_LSI_D_MIN;
_fDmin := DL_LSI_D_MAX;
_fHsum := DL_LSI_ZERO;
FOR i := 0 TO DL_LSI_LAST DO
    IF afDensity[i] > _fDmax THEN _fDmax := afDensity[i]; END_IF
    IF afDensity[i] < _fDmin THEN _fDmin := afDensity[i]; END_IF
    _fHsum := _fHsum + afLayerH[i];
END_FOR
_fDRho := _fDmax - _fDmin;

(*--- 段 3｜意图计算二：平均层高、热流放大因子与分层指数 ---*)
_fHavg := _fHsum / DL_LSI_CNT;                       // 除数常量 4.0
_fGain := DL_LSI_ONE + fHeatIn / DL_LSI_HEAT_REF;    // 除数常量 50.0
_fIndex := _fDRho * _fHavg * _fGain;
_fIndex := LIMIT(DL_LSI_ZERO, _fIndex, DL_LSI_IDX_MAX);
_bRisk  := FALSE;
IF _fIndex >= DL_LSI_LIMIT THEN _bRisk := TRUE; END_IF

(*--- 段 4｜组态域闸：层高合计与密度必须落量程 ---*)
_bDom := TRUE;
IF (_fHsum < DL_LSI_H_MIN) OR (_fHsum > DL_LSI_H_MAX) THEN _bDom := FALSE; END_IF
IF (fHeatIn < DL_LSI_Q_MIN) OR (fHeatIn > DL_LSI_Q_MAX) THEN _bDom := FALSE; END_IF
FOR i := 0 TO DL_LSI_LAST DO
    IF (afDensity[i] < DL_LSI_D_MIN) OR (afDensity[i] > DL_LSI_D_MAX) THEN _bDom := FALSE; END_IF
    IF afLayerH[i] < DL_LSI_ZERO THEN _bDom := FALSE; END_IF
END_FOR

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fDRho <> _fDRho) OR ((_fDRho - _fDRho) <> (_fDRho - _fDRho)) THEN _bMid := FALSE; END_IF
IF (_fHsum <> _fHsum) OR ((_fHsum - _fHsum) <> (_fHsum - _fHsum)) THEN _bMid := FALSE; END_IF
IF (_fHavg <> _fHavg) OR ((_fHavg - _fHavg) <> (_fHavg - _fHavg)) THEN _bMid := FALSE; END_IF
IF (_fGain <> _fGain) OR ((_fGain - _fGain) <> (_fGain - _fGain)) THEN _bMid := FALSE; END_IF
IF (_fIndex <> _fIndex) OR ((_fIndex - _fIndex) <> (_fIndex - _fIndex)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：唯一模拟出口双判（R19） ---*)
_bOut := TRUE;
IF (_fIndex <> _fIndex) OR ((_fIndex - _fIndex) <> (_fIndex - _fIndex)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fStratIndex   := LIMIT(DL_LSI_ZERO, _fIndex, DL_LSI_IDX_MAX);   // 指数限幅下发
    bRolloverRisk := _bRisk;                                        // 风险位按内部意图下发
    bValid        := TRUE;                                          // 本拍结果可信
    FC_DL_LngStratificationIndexCalc := TRUE;                       // 返回值同步置 TRUE
ELSE
    fStratIndex   := 0.0;    // 故障安全值：指数报零 [-] / Fail-safe zero
    bRolloverRisk := TRUE;   // 故障安全值：风险位保守置 TRUE / Fail-safe conservative TRUE
    bValid        := FALSE;  // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LngStratificationIndexCalc := FALSE;                      // 返回值同步置 FALSE
END_IF;
END_FUNCTION
