(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoclaveF0AccumCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 灭菌强度 F0 增量核算（121.1 degC 基准，z = 10 degC）。两出口：
 *                         ① F0 当量速率 —— 当前灭菌温度对应的每分钟等效 121.1 degC 时长，
 *                            121.1 degC 恰为 1.0，131.1 degC 为 10.0；
 *                         ② 本拍 F0 增量 —— 速率乘以采样间隔折成分钟，供调用方跨拍累加。
 *                         本件为 FC 无内部状态，跨拍累计必须由调用侧做加法，头注已声明，
 *                         因此不允许把 fF0 当累计值直接上报无菌放行结论。
 *                         工艺背景：无菌保障水平要求 F0 >= 12 min，温度每低 1 degC 速率降
 *                         至 79 %，故必须用指数式而不是线性折算，否则低温段会严重高估。
 * 入参表 (Inputs)       : fChamberTemp 灭菌腔温度 [degC] 典型 121.1
 *                         fSampleDt    采样间隔 [s] 典型 60.0
 * 出参表 (Outputs)      : fF0 本拍 F0 增量 [min] ｜ fF0Rate 当量速率 [min/min] ｜ bValid
 * 单位 (Units)          : 温度 [degC] ｜ 时间 [s] 与 [min] ｜ 速率 [min/min] ｜ z 值 [degC]
 * 手算算例 (Example)    : fChamberTemp = 121.1 degC，fSampleDt = 60.0 s
 *                         常数：基准温度 121.1 degC，z 值 10.0 degC，LN(10) = 2.3025850930
 *                         ① 温度指数 = (121.1 - 121.1) / 10.0 = 0.0000
 *                         ② 换算指数 = 0.0000 x 2.3025850930 = 0.0000
 *                         ③ 当量速率 = EXP(0.0000) = 1.0000 min/min
 *                         ④ 本拍增量 = 1.0000 x 60.0 / 60.0 = 1.0000 min
 *                         ⑤ 另一算例 fChamberTemp = 131.1 degC → 指数 1.0000
 *                            → 速率 = EXP(2.3025850930) = 10.0000 min/min
 *                            → fSampleDt = 30.0 s 时增量 = 10.0 x 30.0 / 60.0 = 5.0000 min
 *                         ⑥ 两项均在域内 → bValid = TRUE
 *                         备注：EXP 指数先钳在 [-40.0, 80.0]，结构上不可能上溢（LREAL 可表
 *                         到 1E4932，EXP(80) 约 5.5E34），下溢钳到 1E-18 视为已无灭菌作用。
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 温度与采样间隔越域 / 出口
 *                         非有限，均置 bValid = FALSE 且两出口改写安全值 0.0（F0 增量报零
 *                         等价于本拍不贡献灭菌强度，属保守侧）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 2 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 除数常量 10.0 / 60.0，
 *                         EXP 指数已钳位防上溢（R9 饱和硬限反算见上方备注）
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 28/30
 *============================================================================*)
FUNCTION FC_DL_AutoclaveF0AccumCalc : BOOL
VAR_INPUT
    fChamberTemp : LREAL;   // 灭菌腔温度 [degC] / Sterilisation chamber temperature [degC]
    fSampleDt    : LREAL;   // 采样间隔 [s] / Sampling interval [s]
END_VAR
VAR_OUTPUT
    fF0      : LREAL;   // 本拍 F0 增量 [min] / F0 increment of this scan [min]
    fF0Rate  : LREAL;   // 当量速率 [min/min] / Equivalent rate [min per min]
    bValid   : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fExpT   : LREAL := 0.0;   // 温度指数 [-] / Temperature exponent
    _fExpN   : LREAL := 0.0;   // 自然指数 [-] / Natural exponent argument
    _fRate   : LREAL := 0.0;   // 当量速率意图 [min/min] / Equivalent rate intent
    _fInc    : LREAL := 0.0;   // 增量意图 [min] / Increment intent [min]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_AF0_T_REF   : LREAL := 121.1;        // F0 基准温度 [degC] / F0 reference temperature
    DL_AF0_Z       : LREAL := 10.0;         // z 值 [degC] / z value [degC]
    DL_AF0_LN10    : LREAL := 2.3025850930; // LN(10) [-] / Natural log of ten
    DL_AF0_EXP_MIN : LREAL := -40.0;        // 指数下限 [-] / Exponent floor
    DL_AF0_EXP_MAX : LREAL := 80.0;         // 指数上限（防上溢）[-] / Exponent ceiling
    DL_AF0_SEC     : LREAL := 60.0;         // 每分钟秒数 [s/min] / Seconds per minute
    DL_AF0_T_MIN   : LREAL := 0.0;          // 腔温下限 [degC] / Chamber temperature floor
    DL_AF0_T_MAX   : LREAL := 145.0;        // 腔温上限 [degC] / Chamber temperature ceiling
    DL_AF0_DT_MIN  : LREAL := 1.0;          // 采样间隔下限 [s] / Sampling interval floor
    DL_AF0_DT_MAX  : LREAL := 600.0;        // 采样间隔上限 [s] / Sampling interval ceiling
    DL_AF0_RATE_MAX: LREAL := 1.0E6;        // 速率量程上限 [min/min] / Rate ceiling
    DL_AF0_INC_MAX : LREAL := 1.0E6;        // 增量量程上限 [min] / Increment ceiling
    DL_AF0_ZERO    : LREAL := 0.0;          // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：F0 不得以污染值参与无菌放行判定（R19） ---*)
fF0     := 0.0;   // F0 增量安全值 [min] / Safe F0 increment
fF0Rate := 0.0;   // 当量速率安全值 [min/min] / Safe equivalent rate
bValid  := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fChamberTemp <> fChamberTemp) OR ((fChamberTemp - fChamberTemp) <> (fChamberTemp - fChamberTemp)) THEN _bFin := FALSE; END_IF
IF (fSampleDt <> fSampleDt) OR ((fSampleDt - fSampleDt) <> (fSampleDt - fSampleDt)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：腔温与采样间隔必须落量程（间隔必 > 0 才有时间意义） ---*)
_bDom := TRUE;
IF (fChamberTemp < DL_AF0_T_MIN) OR (fChamberTemp > DL_AF0_T_MAX) THEN _bDom := FALSE; END_IF
IF (fSampleDt < DL_AF0_DT_MIN) OR (fSampleDt > DL_AF0_DT_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：温度指数与自然指数（先钳位防上溢） ---*)
_fExpT := (fChamberTemp - DL_AF0_T_REF) / DL_AF0_Z;    // 除数常量 10.0
_fExpN := _fExpT * DL_AF0_LN10;
_fExpN := LIMIT(DL_AF0_EXP_MIN, _fExpN, DL_AF0_EXP_MAX);

(*--- 段 4｜意图计算二：当量速率与本拍增量 ---*)
_fRate := EXP(_fExpN);
_fRate := LIMIT(DL_AF0_ZERO, _fRate, DL_AF0_RATE_MAX);
_fInc  := _fRate * fSampleDt / DL_AF0_SEC;             // 除数常量 60.0
_fInc  := LIMIT(DL_AF0_ZERO, _fInc, DL_AF0_INC_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fExpT <> _fExpT) OR ((_fExpT - _fExpT) <> (_fExpT - _fExpT)) THEN _bMid := FALSE; END_IF
IF (_fExpN <> _fExpN) OR ((_fExpN - _fExpN) <> (_fExpN - _fExpN)) THEN _bMid := FALSE; END_IF
IF (_fRate <> _fRate) OR ((_fRate - _fRate) <> (_fRate - _fRate)) THEN _bMid := FALSE; END_IF
IF (_fInc <> _fInc) OR ((_fInc - _fInc) <> (_fInc - _fInc)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fInc <> _fInc) OR ((_fInc - _fInc) <> (_fInc - _fInc)) THEN _bOut := FALSE; END_IF
IF (_fRate <> _fRate) OR ((_fRate - _fRate) <> (_fRate - _fRate)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fF0     := LIMIT(DL_AF0_ZERO, _fInc, DL_AF0_INC_MAX);      // 本拍增量限幅下发
    fF0Rate := LIMIT(DL_AF0_ZERO, _fRate, DL_AF0_RATE_MAX);    // 当量速率限幅下发
    bValid  := TRUE;                                           // 本拍结果可信
    FC_DL_AutoclaveF0AccumCalc := TRUE;                        // 返回值同步置 TRUE
ELSE
    fF0     := 0.0;   // 故障安全值：本拍不计灭菌强度 [min] / Fail-safe zero
    fF0Rate := 0.0;   // 故障安全值：速率报零 [min/min] / Fail-safe zero
    bValid  := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_AutoclaveF0AccumCalc := FALSE;                       // 返回值同步置 FALSE
END_IF;
END_FUNCTION
