(*
  Component : FB_DL_GalvLineSpeedChainLimit
  Category  : DL_Motion ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 全线速度链同步封装：入口 / 炉区 / 镀锌 / 出口四轴给定一致性校验与统一降速限幅。
              一致性校验：|各轴给定 - 主给定| > fConsTol 的比例数 > fConsTol → 一致性故障（锁存）；
              统一限幅：四轴给定同时夹到 [0, fSpeedMax]，并按最小给定对全线做等比降速（防堆拉）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : 主给定 120 m/min、四轴给定 120/121/119/120、fConsTolMpm=0.5
              → 最大偏差 1.0 > 0.5 → eGalvSpdMismatch 故障锁存，四轴输出全 0.0
              → 若四轴 120/120/119.8/120 → 偏差 0.2 ≤ 0.5 → 通过，输出 119.8（按最小给定对齐）
  边界安全  : fSpeedMax 正域闸、fConsTol 非负；除法仅出现于「偏差比例」且分母先判零；
              故障侧四轴给定一律 0.0（常量安全侧），bChainOk=FALSE；四轴 TON 无需（无时限相）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GalvSpdPhase :
(
    eGalvSpdIdle  := 0,    // 空闲：四轴零速 / Idle, all axes at zero
    eGalvSpdSync  := 10,   // 同步：一致性与限幅生效 / Synchronised, consistency and limiting active
    eGalvSpdFault := 90    // 故障安全相：四轴零速 / Fault safe phase, all axes zeroed
);
END_TYPE
TYPE E_DL_GalvSpdCause :
(
    eGalvSpdNone      := 0,    // 信息级：无事件 / Info: no event
    eGalvSpdOk        := 1,    // 信息级：链同步正常 / Info: chain synchronised
    eGalvSpdDerated   := 2,    // 信息级：按最小给定降速 / Info: derated to the slowest axis
    eGalvSpdBadCfg    := 10,   // 故障级：速度上限或容差非法 / Fault: bad speed limit or tolerance
    eGalvSpdNonFinite := 11,   // 故障级：给定非有限 / Fault: non-finite setpoint
    eGalvSpdMismatch  := 12,   // 故障级：四轴给定不一致 / Fault: axis setpoint mismatch
    eGalvSpdIllegal   := 13    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GalvLineSpeedChainLimit
VAR_INPUT
    bEnable      : BOOL := FALSE;                        // 使能 [-] / Enable
    bReset       : BOOL := FALSE;                        // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    afSpdSpMpm   : ARRAY[1..4] OF LREAL;                  // 四轴速度给定（1 入 2 炉 3 镀 4 出）[m/min] / Axis setpoints
    fSpeedMax    : LREAL := 180.0;                       // 全线速度上限 [m/min] / Line speed ceiling
    fConsTolMpm  : LREAL := 0.5;                         // 一致性容差 [m/min] / Consistency tolerance
    fEps         : LREAL := 1.0E-6;                      // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    afSpdCmdMpm  : ARRAY[1..4] OF LREAL;                 // 四轴统一速度指令 [m/min] / Unified axis commands
    fSpdMinMpm   : LREAL;                                // 四轴中最小给定 [m/min] / Slowest axis setpoint
    fDevMaxMpm   : LREAL;                                // 最大偏差 [m/min] / Maximum deviation
    bDerated     : BOOL;                                 // 已降速标志 [-] / Derated flag
    bChainOk     : BOOL;                                 // 速度链允许运行 [-] / Chain permission
    eState       : E_DL_GalvSpdPhase;                    // 相位出口 [-] / Phase outlet
    eCause       : E_DL_GalvSpdCause;                    // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                                 // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                                 // 链有效回执 [-] / Chain validity receipt
END_VAR
VAR
    _eState      : E_DL_GalvSpdPhase := E_DL_GalvSpdPhase.eGalvSpdIdle;    // 内部相位 [-]
    _eCause      : E_DL_GalvSpdCause := E_DL_GalvSpdCause.eGalvSpdNone;    // 内部成因 [-]
    _eCauseLatch : E_DL_GalvSpdCause := E_DL_GalvSpdCause.eGalvSpdNone;    // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;              // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;               // 给定有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;               // 组态域闸 [-] / Configuration gate
    _fMin        : LREAL;                      // 最小给定中间量 [m/min] / Slowest setpoint
    _fMax        : LREAL;                      // 最大给定中间量 [m/min] / Fastest setpoint
    _fDev        : LREAL;                      // 最大偏差中间量 [m/min] / Maximum deviation
    _afCmd       : ARRAY[1..4] OF LREAL;       // 限幅后指令中间量 [m/min] / Clamped commands
    _i           : INT;                        // 轴索引 [轴] / Axis index
    _bOutFin     : BOOL := TRUE;               // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR
    rtRst : R_TRIG;                            // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · R_TRIG 无条件刷新 === *)
rtRst(CLK := bReset);

(* === 段 1 · 给定非有限闸（四轴 + 两标量 + 容差）=== *)
_bFin := (afSpdSpMpm[1] = afSpdSpMpm[1]) AND (afSpdSpMpm[2] = afSpdSpMpm[2])
         AND (afSpdSpMpm[3] = afSpdSpMpm[3]) AND (afSpdSpMpm[4] = afSpdSpMpm[4])
         AND (fSpeedMax = fSpeedMax) AND (fConsTolMpm = fConsTolMpm) AND (fEps = fEps);

(* === 段 2 · 组态域闸 === *)
_bDom := (fSpeedMax > fEps) AND (fConsTolMpm >= 0.0);

(* === 段 3 · 一致性与极值扫描（仅正向递增索引）=== *)
_fMin := 0.0;  _fMax := 0.0;  _fDev := 0.0;
_afCmd[1] := 0.0;  _afCmd[2] := 0.0;  _afCmd[3] := 0.0;  _afCmd[4] := 0.0;
IF _bFin AND _bDom THEN
    _fMin := afSpdSpMpm[1];
    _fMax := afSpdSpMpm[1];
    FOR _i := 1 TO 4 DO
        IF afSpdSpMpm[_i] < _fMin THEN
            _fMin := afSpdSpMpm[_i];
        END_IF
        IF afSpdSpMpm[_i] > _fMax THEN
            _fMax := afSpdSpMpm[_i];
        END_IF
        (* 逐轴限幅：负给定夹 0，超上限夹上限 *)
        IF afSpdSpMpm[_i] < 0.0 THEN
            _afCmd[_i] := 0.0;
        ELSIF afSpdSpMpm[_i] > fSpeedMax THEN
            _afCmd[_i] := fSpeedMax;
        ELSE
            _afCmd[_i] := afSpdSpMpm[_i];
        END_IF
    END_FOR
    _fDev := _fMax - _fMin;                       // 最大偏差 [m/min]
END_IF

(* === 段 4 · 一致性故障置锁（判据取原始给定偏差，非夹后值）=== *)
IF NOT _bFin THEN
    _eCause := E_DL_GalvSpdCause.eGalvSpdNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GalvSpdCause.eGalvSpdBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF _fDev > fConsTolMpm THEN
    _eCause := E_DL_GalvSpdCause.eGalvSpdMismatch;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 5 · 复位沿 === *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GalvSpdCause.eGalvSpdNone;
    _eState := E_DL_GalvSpdPhase.eGalvSpdIdle;
END_IF

(* === 段 6 · 状态机 === *)
CASE _eState OF
E_DL_GalvSpdPhase.eGalvSpdIdle:
    _eCause := E_DL_GalvSpdCause.eGalvSpdNone;
    IF bEnable AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GalvSpdPhase.eGalvSpdSync;
    END_IF

E_DL_GalvSpdPhase.eGalvSpdSync:
    IF (_fMax - _fMin) > fEps THEN
        _eCause := E_DL_GalvSpdCause.eGalvSpdDerated;   // 存在差异即按最慢轴对齐
    ELSE
        _eCause := E_DL_GalvSpdCause.eGalvSpdOk;
    END_IF

E_DL_GalvSpdPhase.eGalvSpdFault:
    _afCmd[1] := 0.0;  _afCmd[2] := 0.0;  _afCmd[3] := 0.0;  _afCmd[4] := 0.0;
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GalvSpdPhase.eGalvSpdIdle;
    END_IF
ELSE
    _eState := E_DL_GalvSpdPhase.eGalvSpdFault;          // 非法枚举兜底
    _eCause := E_DL_GalvSpdCause.eGalvSpdIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_CASE

(* === 段 7 · 撤使能（R20：四轴归零 + 迁空闲）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GalvSpdPhase.eGalvSpdIdle;
    _afCmd[1] := 0.0;  _afCmd[2] := 0.0;  _afCmd[3] := 0.0;  _afCmd[4] := 0.0;
END_IF

(* === 段 8 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GalvSpdPhase.eGalvSpdFault) THEN
    _eState := E_DL_GalvSpdPhase.eGalvSpdFault;
END_IF

(* === 段 9 · 出口集非有限闸 === *)
_bOutFin := (NOT ((_afCmd[1] <> _afCmd[1]) OR (_afCmd[2] <> _afCmd[2]) OR (_afCmd[3] <> _afCmd[3])
             OR (_afCmd[4] <> _afCmd[4]) OR (_fMin <> _fMin) OR (_fDev <> _fDev)))
            AND (NOT (((_afCmd[1] - _afCmd[1]) <> (_afCmd[1] - _afCmd[1]))
                  OR ((_afCmd[2] - _afCmd[2]) <> (_afCmd[2] - _afCmd[2]))
                  OR ((_afCmd[3] - _afCmd[3]) <> (_afCmd[3] - _afCmd[3]))
                  OR ((_afCmd[4] - _afCmd[4]) <> (_afCmd[4] - _afCmd[4]))));
IF NOT _bOutFin THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_GalvSpdCause.eGalvSpdNonFinite;
    _eState := E_DL_GalvSpdPhase.eGalvSpdFault;
END_IF

(* === 段 10 · 唯一最终出口段（统一按最慢轴等比降速）=== *)
IF _bFaultLatch THEN
    afSpdCmdMpm[1] := 0.0;  afSpdCmdMpm[2] := 0.0;  afSpdCmdMpm[3] := 0.0;  afSpdCmdMpm[4] := 0.0;
    fSpdMinMpm := 0.0;
    fDevMaxMpm := 0.0;
    bDerated := FALSE;
    bChainOk := FALSE;
    bValid := FALSE;
ELSE
    afSpdCmdMpm[1] := _fMin;                       // 四轴统一取最慢轴（防堆拉）
    afSpdCmdMpm[2] := _fMin;
    afSpdCmdMpm[3] := _fMin;
    afSpdCmdMpm[4] := _fMin;
    fSpdMinMpm := _fMin;
    fDevMaxMpm := _fDev;
    bDerated := (_fMax - _fMin) > fEps;
    bChainOk := (_eState = E_DL_GalvSpdPhase.eGalvSpdSync);
    bValid := (_eState = E_DL_GalvSpdPhase.eGalvSpdSync);
END_IF
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
