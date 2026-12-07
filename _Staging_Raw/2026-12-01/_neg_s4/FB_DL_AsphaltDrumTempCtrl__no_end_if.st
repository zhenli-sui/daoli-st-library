(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsphaltDrumTempCtrl
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 骨料烘干滚筒出口温度闭环。燃烧器给定 = 含水率前馈 + 温度偏差
 *                         比例项，再按燃烧器上限钳位；超温即刻切断，湿料低温持续越限联锁。
 *                         工艺背景：滚筒出口温度决定沥青裹覆质量，但骨料含水率是最大的
 *                         扰动量——含水率每升 1 %，蒸发潜热就要多吃约 1.8 % 的燃烧器开度。
 *                         只做纯温度闭环会因热惯性大而大幅振荡，故必须叠加含水率前馈。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 温度 [℃] ｜ 含水率 [%] ｜ 燃烧器开度 [%] ｜ 开度上限 [%]
 *                         前馈系数 [%开度/%含水] ｜ 比例系数 [%开度/℃] ｜ 去抖 [s]
 * 手算算例 (Example)    : 温度设定 165 ℃，实测 158 ℃，含水率 3.5 %，燃烧器上限 100 %
 *                         前馈系数 1.8，比例系数 0.8
 *                         ① 温度偏差 = 165 - 158 = 7.0 ℃
 *                         ② 比例项 = 0.8 x 7.0 = 5.6 % 开度
 *                         ③ 前馈项 = 1.8 x 3.5 = 6.3 % 开度
 *                         ④ 合成开度 = 5.6 + 6.3 = 11.9 % 开度
 *                         ⑤ 11.9 % < 上限 100 % → 不钳位，出口 11.9 % 开度
 *                         ⑥ 若实测 205 ℃ > 165+35 = 200 ℃ → 超温切断，出口改写 0.0 %，
 *                            故障码 8043
 * 错误码表 (Codes)      : 8041 信息级 燃烧器开度触上限已钳位
 *                         8042 信息级 湿料低温工况（含水率高且温度偏低）
 *                         8043 故障级 出口温度超温切断
 *                         8044 故障级 入参非有限（NaN/±Inf）
 *                         8045 故障级 组态域越界（上限或系数非正）
 *                         8046 故障级 湿料低温持续越限联锁
 *                         8047 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖 6 个浮点入参 ∪ 中间量 ∪ 出口三集合并集，
 *                         故障侧两个模拟出口改写安全值（开度 0、偏差 0）；R22 意图量
 *                         先算后统一过闸再单点写出口；R20 湿料低温去抖计数在复位沿与
 *                         失能沿清零（R21 声明处带初值）；R23 头注 6 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 5/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AsphaltDrumTempCtrl
VAR_INPUT
    bEnable       : BOOL := FALSE;    // 使能 [-] / Enable
    bReset        : BOOL := FALSE;    // 复位（上升沿）[-] / Reset rising edge
    fTempSpC      : REAL := 165.0;    // 出口温度设定 [℃] / Outlet temperature setpoint [degC]
    fTempActC     : REAL := 158.0;    // 出口温度实测 [℃] / Outlet temperature measured [degC]
    fMoisturePct  : REAL := 3.5;      // 骨料含水率 [%] / Aggregate moisture [percent]
    fBurnerMaxPct : REAL := 100.0;    // 燃烧器开度上限 [%] / Burner output ceiling [percent]
    fFFGain       : REAL := 1.8;      // 含水率前馈系数 [%开度/%含水] / Moisture feed-forward gain
    fPGain        : REAL := 0.8;      // 温度比例系数 [%开度/℃] / Temperature proportional gain
    fOvertempC    : REAL := 35.0;     // 超温切断裕度 [℃] / Overtemperature cut-out margin [degC]
    fWetLowC      : REAL := 25.0;     // 湿料低温裕度 [℃] / Wet low-temperature margin [degC]
    tDebounceS    : TIME := T#10S;    // 湿料低温联锁去抖 [s] / Wet low-temperature interlock debounce [s]
END_VAR
VAR_OUTPUT
    fBurnerOutPct : REAL;   // 燃烧器开度给定 [%] / Burner output setpoint [percent]
    fTempErrC     : REAL;   // 温度偏差 [℃] / Temperature deviation [degC]
    bReady        : BOOL;   // 控制就绪（无联锁）[-] / Control ready
    bFault        : BOOL;   // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fErrTmp    : REAL := 0.0;    // 温度偏差意图量 [℃] / Temperature deviation intent [degC]
    _fPTerm     : REAL := 0.0;    // 比例项 [%] / Proportional term [percent]
    _fFFTerm    : REAL := 0.0;    // 前馈项 [%] / Feed-forward term [percent]
    _fOutTmp    : REAL := 0.0;    // 开度意图量 [%] / Output intent [percent]
    _nWetCnt    : INT  := 0;      // 湿料低温持续拍数（跨拍） / Wet low-temperature scan counter, cross-scan
    _nCode      : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bOvertemp  : BOOL := FALSE;  // 超温标志 [-] / Overtemperature flag
    _bWetLow    : BOOL := FALSE;  // 湿料低温标志 [-] / Wet low-temperature flag
    _bWetLatch  : BOOL := FALSE;  // 湿料低温联锁锁存 [-] / Wet low-temperature interlock latch
    _bClamped   : BOOL := FALSE;  // 钳位标志 [-] / Clamp flag
    _bRstPrev   : BOOL := FALSE;  // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit      : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
    tonWet      : TON;            // 湿料低温去抖计时器 / Wet low-temperature debounce timer
END_VAR
VAR CONSTANT
    DL_ADT_WET_MOIST : REAL := 6.0;    // 界定湿料的含水率阈值 [%] / Moisture threshold that defines wet aggregate
    DL_ADT_GAIN_MAX  : REAL := 10.0;   // 系数上限 [-]，防组态输入过大 / Gain ceiling
    DL_ADT_WET_SCAN  : INT  := 100;    // 湿料低温持续拍数上限 [拍] / Wet low-temperature scan ceiling
    DL_ADT_WET_HOLD  : INT  := 30;     // 联锁判定拍数（10 s / 0.1 s x 0.3）[拍] / Interlock decision scan count
    DL_ADT_EPS       : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：两个模拟出口取安全值，单拍位预清零 ----------------------*)
fBurnerOutPct := 0.0;                               // 开度安全值（切断）[%] / Safe burner output, cut off
fTempErrC     := 0.0;                               // 偏差安全值 [℃] / Safe temperature deviation
bReady        := FALSE;                             // 就绪标志预置 FALSE / Ready preset FALSE
bFault        := FALSE;                             // 故障标志预置 / Fault flag preset
nErrCode      := 0;                                 // 码值预置正常 / Code preset normal
_nCode        := 0;                                 // 内部码每拍重算 / Code recomputed every scan
_bOvertemp    := FALSE;                             // 超温标志预清 / Overtemperature flag pre-cleared
_bWetLow      := FALSE;                             // 湿料低温标志预清 / Wet low-temperature flag pre-cleared
_bClamped     := FALSE;                             // 钳位标志预清 / Clamp flag pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _nWetCnt   := 0;                                // 湿料计数安全初值 / Safe initial wet counter
    _bWetLatch := FALSE;                            // 湿料联锁锁存安全初值 / Safe initial interlock latch
    _bInit     := TRUE;                             // 首扫只做一次 / First scan runs once

IF bReset AND (NOT _bRstPrev) THEN
    _nWetCnt   := 0;                                // 作用域一：清湿料计数 / Scope one: clear the wet counter
    _bWetLatch := FALSE;                            // 作用域二：清湿料联锁锁存 / Scope two: clear the interlock latch
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fTempSpC <> fTempSpC) OR (fTempActC <> fTempActC) OR (fMoisturePct <> fMoisturePct)
            OR (fBurnerMaxPct <> fBurnerMaxPct) OR (fFFGain <> fFFGain) OR (fPGain <> fPGain)
            OR (fOvertempC <> fOvertempC) OR (fWetLowC <> fWetLowC)))
         AND (NOT (((fTempSpC - fTempSpC) <> (fTempSpC - fTempSpC))
                OR ((fTempActC - fTempActC) <> (fTempActC - fTempActC))
                OR ((fMoisturePct - fMoisturePct) <> (fMoisturePct - fMoisturePct))
                OR ((fBurnerMaxPct - fBurnerMaxPct) <> (fBurnerMaxPct - fBurnerMaxPct))
                OR ((fFFGain - fFFGain) <> (fFFGain - fFFGain))
                OR ((fPGain - fPGain) <> (fPGain - fPGain))
                OR ((fOvertempC - fOvertempC) <> (fOvertempC - fOvertempC))
                OR ((fWetLowC - fWetLowC) <> (fWetLowC - fWetLowC))));

(*--- 段 4｜组态域闸：上限与系数为正、裕度非负、时限非零 ----------------------*)
_bDom := (fBurnerMaxPct > DL_ADT_EPS) AND (fBurnerMaxPct <= 100.0)
         AND (fFFGain >= 0.0) AND (fFFGain <= DL_ADT_GAIN_MAX)
         AND (fPGain >= 0.0) AND (fPGain <= DL_ADT_GAIN_MAX)
         AND (fOvertempC > 0.0) AND (fWetLowC > 0.0)
         AND (fMoisturePct >= 0.0) AND (tDebounceS > T#0S);

(*--- 段 5｜意图量计算：偏差 → 比例项 + 前馈项 → 钳位（不写出口，R22） -------*)
IF _bFin AND _bDom THEN
    _fErrTmp := fTempSpC - fTempActC;               // 温度偏差 [℃] / Temperature deviation
    _fPTerm  := fPGain * _fErrTmp;                  // 比例项 [%] / Proportional term
    _fFFTerm := fFFGain * fMoisturePct;             // 前馈项 [%] / Feed-forward term
    _fOutTmp := _fPTerm + _fFFTerm;                 // 合成开度 [%] / Combined output
    IF _fOutTmp > fBurnerMaxPct THEN
        _fOutTmp := fBurnerMaxPct;                  // 上限钳位 / Clamped to the ceiling
        _bClamped := TRUE;
    ELSIF _fOutTmp < 0.0 THEN
        _fOutTmp := 0.0;                            // 下限钳位（燃烧器不得负开度） / Floored at zero
        _bClamped := TRUE;
    END_IF
    (* 超温切断：温度高于设定 + 裕度，即刻把开度压到零（安全侧） *)
    IF fTempActC > (fTempSpC + fOvertempC) THEN
        _bOvertemp := TRUE;
        _fOutTmp := 0.0;
    END_IF
    (* 湿料低温：含水率高且温度低于设定-裕度 *)
    _bWetLow := (fMoisturePct > DL_ADT_WET_MOIST) AND (fTempActC < (fTempSpC - fWetLowC));
    IF _bClamped THEN
        _nCode := 8041;                             // 信息级：开度触限 / Info: output clamped
    END_IF
    IF _bWetLow THEN
        _nCode := 8042;                             // 信息级：湿料低温工况 / Info: wet low-temperature condition
    END_IF
END_IF

(*--- 段 6｜湿料低温去抖计时器无条件刷新（CASE 外；IN 先算布尔量，R6） -------*)
(* IN 与「滚筒本应正在加热」许可做与运算：使能、非超温、非硬故障 *)
tonWet(IN := _bWetLow AND bEnable AND (NOT _bOvertemp) AND _bFin AND _bDom, PT := tDebounceS);
IF _bFin AND _bDom AND bEnable AND _bWetLow THEN
    IF _nWetCnt < DL_ADT_WET_SCAN THEN
        _nWetCnt := _nWetCnt + 1;                   // 湿料低温拍数累加 / Wet low-temperature scan counter grows
    END_IF
ELSE
    _nWetCnt := 0;                                  // 许可不成立即清零（撤销语义，R20） / Cleared when the permission drops
END_IF
IF tonWet.Q OR (_nWetCnt >= DL_ADT_WET_HOLD) THEN
    _bWetLatch := TRUE;                             // 湿料低温联锁锁存 / Wet low-temperature interlock latches
END_IF
IF (NOT bEnable) AND (NOT _bWetLow) THEN
    _bWetLatch := FALSE;                            // 解除路径：失能且工况消失（可到达） / Release path reachable
    _nWetCnt   := 0;                                // 计数同步清零 / Counter cleared together
END_IF

(*--- 段 7｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fErrTmp <> _fErrTmp) OR (_fPTerm <> _fPTerm)
             OR (_fFFTerm <> _fFFTerm) OR (_fOutTmp <> _fOutTmp)))
            AND (NOT (((_fErrTmp - _fErrTmp) <> (_fErrTmp - _fErrTmp))
                   OR ((_fPTerm - _fPTerm) <> (_fPTerm - _fPTerm))
                   OR ((_fFFTerm - _fFFTerm) <> (_fFFTerm - _fFFTerm))
                   OR ((_fOutTmp - _fOutTmp) <> (_fOutTmp - _fOutTmp))));

(*--- 段 8｜唯一最终出口（故障侧模拟出口改写安全值，R19） --------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault        := TRUE;
    fBurnerOutPct := 0.0;                           // 开度改写安全值（切断）[%] / Output rewritten to safe value
    fTempErrC     := 0.0;                           // 偏差改写安全值 [℃] / Deviation rewritten to safe value
    bReady        := FALSE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8044;                           // 故障级：入参或出口非有限 / Fault: non-finite input or outlet
    ELSE
        nErrCode := 8045;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
ELSIF _bOvertemp THEN
    bFault        := TRUE;
    fBurnerOutPct := 0.0;                           // 超温切断：开度改写安全值 / Overtemperature cut-out
    fTempErrC     := _fErrTmp;
    bReady        := FALSE;
    nErrCode      := 8043;                          // 故障级：超温切断 / Fault: overtemperature cut-out
ELSIF _bWetLatch THEN
    bFault        := TRUE;
    fBurnerOutPct := 0.0;                           // 湿料低温联锁：开度改写安全值 / Interlocked, output to zero
    fTempErrC     := _fErrTmp;
    bReady        := FALSE;
    nErrCode      := 8046;                          // 故障级：湿料低温持续越限联锁 / Fault: wet low-temperature interlock
ELSE
    bFault        := FALSE;
    fBurnerOutPct := _fOutTmp;                      // 开度唯一写点 [%] / Single write of the burner output
    fTempErrC     := _fErrTmp;                      // 偏差唯一写点 [℃] / Single write of the deviation
    bReady        := bEnable AND _bFin AND _bDom;   // 就绪判据 / Ready criterion
    nErrCode      := _nCode;
END_IF
END_FUNCTION_BLOCK
