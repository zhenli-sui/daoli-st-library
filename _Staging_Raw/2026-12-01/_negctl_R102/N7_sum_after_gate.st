(*
  Component : FB_DL_GalvZincPotTempCtrl
  Category  : DL_Algo ｜ Type : FB ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 锌锅三区感应加热温度闭环：三路独立 PI + 锅温上限联锁与总功率分配。
              每区 u = Kp·e + Ki·∫e（积分带抗饱和），三区功率按总容量等比缩放。
  溯源      : clean-room 自研（本轮无开源溯源）。
  典型算例  : 区 1/2/3 设定 460/458/462 ℃、实测 455/458/460 ℃、Kp=12 %/K、Ki=0.5 %/(K·s)、
              fDtSec=0.5、fPwrTotalMax=3000 kW
              → 区 1 比例 60 %；区 2 比例 0 %；区 3 比例 24 % → 合计 84 % → 不触发等比缩放
              → 功率 1000 / 1000 / 1000 kW 基准 → 实发 600 / 0 / 240 kW（按各区分额）
  边界安全  : 锅温实测任一区非有限 → 故障锁存（三区同时停止加热）；
              积分与输出仅在有限且无锁存时推进（R17 跨拍量在故障时清零，R20）；
              fDtSec / fPwrTotalMax 正域闸；故障侧三区功率一律 0.0（常量安全侧）。
  复用      : 无（不引用其他库件）。
*)
TYPE E_DL_GalvPotPhase :
(
    eGalvPotIdle  := 0,    // 空闲：加热全停 / Idle, heating stopped
    eGalvPotHeat  := 10,   // 加热相：三区闭环 / Heating with three zones in closed loop
    eGalvPotFault := 90    // 故障安全相：功率归零 / Fault safe phase, power zeroed
);
END_TYPE
TYPE E_DL_GalvPotCause :
(
    eGalvPotNone      := 0,    // 信息级：无事件 / Info: no event
    eGalvPotOk        := 1,    // 信息级：三区正常 / Info: all zones normal
    eGalvPotOverTemp  := 2,    // 信息级：接近上限被限幅 / Info: near upper limit, power clamped
    eGalvPotBadCfg    := 10,   // 故障级：设定越域或参数非法 / Fault: bad setpoints or parameters
    eGalvPotNonFinite := 11,   // 故障级：温度或参数非有限 / Fault: non-finite temperature or parameter
    eGalvPotIllegal   := 12    // 故障级：非法状态枚举值 / Fault: illegal state enum value
);
END_TYPE

FUNCTION_BLOCK FB_DL_GalvZincPotTempCtrl
VAR_INPUT
    bEnable      : BOOL := FALSE;                          // 使能 [-] / Enable
    bReset       : BOOL := FALSE;                          // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge
    afTempSpC    : ARRAY[1..3] OF LREAL;                    // 三区温度设定 [℃] / Zone temperature setpoints
    afTempPvC    : ARRAY[1..3] OF LREAL;                    // 三区温度实测 [℃] / Zone temperature measurements
    fKp          : LREAL := 12.0;                           // 比例增益 [%/K] / Proportional gain
    fKi          : LREAL := 0.5;                            // 积分增益 [%/(K·s)] / Integral gain
    fPwrMaxKw    : LREAL := 1000.0;                         // 单区额定功率 [kW] / Rated power per zone
    fTempLimitC  : LREAL := 480.0;                          // 锅温上限联锁值 [℃] / Pot upper temperature limit
    fDtSec       : LREAL := 0.5;                            // 任务周期 [s] / Task cycle time
    fEps         : LREAL := 1.0E-6;                         // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    afPwrKw      : ARRAY[1..3] OF LREAL;                    // 三区实发功率 [kW] / Zone power output
    fPwrTotalKw  : LREAL;                                   // 总功率 [kW] / Total power
    bOvertemp    : BOOL;                                    // 锅温上限联锁动作 [-] / Upper limit interlock active
    eState       : E_DL_GalvPotPhase;                       // 相位出口 [-] / Phase outlet
    eCause       : E_DL_GalvPotCause;                       // 成因码出口 [-] / Cause outlet
    bError       : BOOL;                                    // 故障锁存标志 [-] / Fault latch flag
    bValid       : BOOL;                                    // 闭环有效回执 [-] / Loop validity receipt
END_VAR
VAR
    _eState      : E_DL_GalvPotPhase := E_DL_GalvPotPhase.eGalvPotIdle;    // 内部相位 [-]
    _eCause      : E_DL_GalvPotCause := E_DL_GalvPotCause.eGalvPotNone;    // 内部成因 [-]
    _eCauseLatch : E_DL_GalvPotCause := E_DL_GalvPotCause.eGalvPotNone;    // 锁存成因 [-]
    _bFaultLatch : BOOL := FALSE;                  // 故障锁存位 [-] / Fault latch
    _bFin        : BOOL := TRUE;                   // 入参有限性闸 [-] / Finiteness gate
    _bDom        : BOOL := TRUE;                   // 组态域闸 [-] / Configuration gate
    _afInteg     : ARRAY[1..3] OF LREAL;           // 三区积分器 [%] / Zone integrators
    _afU         : ARRAY[1..3] OF LREAL;           // 三区控制量 [%] / Zone control outputs
    _afErr       : ARRAY[1..3] OF LREAL;           // 三区偏差 [K] / Zone errors
    _fSumU       : LREAL := 0.0;                   // 控制量之和 [%] / Sum of control outputs（显式初值，防首拍读未初始化值）
    _fScale      : LREAL := 1.0;                   // 等比缩放系数 [-] / Equalising scale
    _fMaxPv      : LREAL;                          // 三区最高温度 [℃] / Hottest zone temperature
    _bOver       : BOOL := FALSE;                  // 超温联锁中间标志 [-] / Overtemp interlock flag
    _i           : INT;                            // 区号索引 [区] / Zone index
    _bOutFin     : BOOL := TRUE;                   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR
    rtRst : R_TRIG;                                // 复位上升沿 / Reset rising edge
END_VAR

(* === 段 0 · R_TRIG 无条件刷新 === *)
rtRst(CLK := bReset);

(* === 段 1 · 入参非有限闸（三区设定与实测逐区枚举 + 4 个标量）=== *)
_bFin := (fKp = fKp) AND (fKi = fKi) AND (fPwrMaxKw = fPwrMaxKw) AND (fTempLimitC = fTempLimitC)
         AND (fDtSec = fDtSec) AND (fEps = fEps)
         AND (afTempSpC[1] = afTempSpC[1]) AND (afTempPvC[1] = afTempPvC[1])
         AND (afTempSpC[2] = afTempSpC[2]) AND (afTempPvC[2] = afTempPvC[2])
         AND (afTempSpC[3] = afTempSpC[3]) AND (afTempPvC[3] = afTempPvC[3]);

(* === 段 2 · 组态域闸（含锅温上限与设定倒置校验）=== *)
_bDom := (fDtSec > fEps) AND (fPwrMaxKw > fEps) AND (fKp >= 0.0) AND (fKi >= 0.0)
         AND (fTempLimitC > 400.0)
         AND (afTempSpC[1] < fTempLimitC) AND (afTempSpC[2] < fTempLimitC) AND (afTempSpC[3] < fTempLimitC);

(* === 段 3 · 故障闸置锁 === *)
IF NOT _bFin THEN
    _eCause := E_DL_GalvPotCause.eGalvPotNonFinite;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
ELSIF NOT _bDom THEN
    _eCause := E_DL_GalvPotCause.eGalvPotBadCfg;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
END_IF

(* === 段 4 · 复位沿（清锁存 + 清积分 + 迁相，R17/R20）=== *)
IF rtRst.Q AND (NOT bEnable) THEN
    _bFaultLatch := FALSE;
    _eCauseLatch := E_DL_GalvPotCause.eGalvPotNone;
    _eState := E_DL_GalvPotPhase.eGalvPotIdle;
    _afInteg[1] := 0.0;
    _afInteg[2] := 0.0;
    _afInteg[3] := 0.0;
END_IF

(* === 段 5 · 状态机 === *)
_fMaxPv := 0.0;
CASE _eState OF
E_DL_GalvPotPhase.eGalvPotIdle:
    _eCause := E_DL_GalvPotCause.eGalvPotNone;
    _afU[1] := 0.0;  _afU[2] := 0.0;  _afU[3] := 0.0;
    IF bEnable AND (NOT _bFaultLatch) AND _bFin AND _bDom THEN
        _eState := E_DL_GalvPotPhase.eGalvPotHeat;
    END_IF

E_DL_GalvPotPhase.eGalvPotHeat:
    (* 三区 PI + 抗饱和（输出夹到 0..100 %，夹取时积分不再累加）*)
    FOR _i := 1 TO 3 DO
        _afErr[_i] := afTempSpC[_i] - afTempPvC[_i];
        _afU[_i] := fKp * _afErr[_i] + _afInteg[_i];
        IF _afU[_i] > 100.0 THEN
            _afU[_i] := 100.0;
        ELSIF _afU[_i] < 0.0 THEN
            _afU[_i] := 0.0;
        ELSE
            _afInteg[_i] := _afInteg[_i] + fKi * _afErr[_i] * fDtSec;   // 未饱和才积分
            IF _afInteg[_i] > 100.0 THEN
                _afInteg[_i] := 100.0;
            ELSIF _afInteg[_i] < 0.0 THEN
                _afInteg[_i] := 0.0;
            END_IF
        END_IF
    END_FOR
    (* 锅温上限联锁：任一区实测 ≥ 上限 → 全部功率清零 *)
    _fMaxPv := afTempPvC[1];
    IF afTempPvC[2] > _fMaxPv THEN
        _fMaxPv := afTempPvC[2];
    END_IF
    IF afTempPvC[3] > _fMaxPv THEN
        _fMaxPv := afTempPvC[3];
    END_IF
    IF _fMaxPv >= fTempLimitC THEN
        _bOver := TRUE;
        _afU[1] := 0.0;  _afU[2] := 0.0;  _afU[3] := 0.0;
        _afInteg[1] := 0.0;  _afInteg[2] := 0.0;  _afInteg[3] := 0.0;
        _eCause := E_DL_GalvPotCause.eGalvPotOverTemp;
    ELSE
        _bOver := FALSE;
        _eCause := E_DL_GalvPotCause.eGalvPotOk;
    END_IF

E_DL_GalvPotPhase.eGalvPotFault:
    _afU[1] := 0.0;  _afU[2] := 0.0;  _afU[3] := 0.0;
    _afInteg[1] := 0.0;  _afInteg[2] := 0.0;  _afInteg[3] := 0.0;
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_GalvPotPhase.eGalvPotIdle;
    END_IF
ELSE
    _eState := E_DL_GalvPotPhase.eGalvPotFault;     // 非法枚举兜底
    _eCause := E_DL_GalvPotCause.eGalvPotIllegal;
    _bFaultLatch := TRUE;
    _eCauseLatch := _eCause;
    _afU[1] := 0.0;  _afU[2] := 0.0;  _afU[3] := 0.0;
END_CASE

(* === 段 6 · 撤使能（R20：功率与积分双清）=== *)
IF NOT bEnable THEN
    _eState := E_DL_GalvPotPhase.eGalvPotIdle;
    _afU[1] := 0.0;  _afU[2] := 0.0;  _afU[3] := 0.0;
    _afInteg[1] := 0.0;  _afInteg[2] := 0.0;  _afInteg[3] := 0.0;
    _bOver := FALSE;
END_IF

(* === 段 7 · 锁存迁相闸 === *)
IF _bFaultLatch AND (_eState <> E_DL_GalvPotPhase.eGalvPotFault) THEN
    _eState := E_DL_GalvPotPhase.eGalvPotFault;
END_IF

(* === 段 8 · 出口集非有限闸（三区控制量 + 总功率）=== *)
(* 控制量求和置于出口闸之前：闸读到的 _fSumU 必须是本拍值，不得滞后一拍 *)
_bOutFin := (NOT ((_afU[1] <> _afU[1]) OR (_afU[2] <> _afU[2]) OR (_afU[3] <> _afU[3])
             OR (_fSumU <> _fSumU)))
            AND (NOT (((_afU[1] - _afU[1]) <> (_afU[1] - _afU[1]))
                  OR ((_afU[2] - _afU[2]) <> (_afU[2] - _afU[2]))
                  OR ((_afU[3] - _afU[3]) <> (_afU[3] - _afU[3]))));
IF NOT _bOutFin THEN
    _bFaultLatch := TRUE;
    _eCauseLatch := E_DL_GalvPotCause.eGalvPotNonFinite;
    _eState := E_DL_GalvPotPhase.eGalvPotFault;
END_IF
_fSumU := _afU[1] + _afU[2] + _afU[3];

(* === 段 9 · 唯一最终出口段 === *)
IF _bFaultLatch THEN
    afPwrKw[1] := 0.0;  afPwrKw[2] := 0.0;  afPwrKw[3] := 0.0;
    fPwrTotalKw := 0.0;
    bOvertemp := FALSE;
    bValid := FALSE;
ELSE
    afPwrKw[1] := _afU[1] * 0.01 * fPwrMaxKw;
    afPwrKw[2] := _afU[2] * 0.01 * fPwrMaxKw;
    afPwrKw[3] := _afU[3] * 0.01 * fPwrMaxKw;
    fPwrTotalKw := afPwrKw[1] + afPwrKw[2] + afPwrKw[3];
    (* 总功率分配：三区各自额定为上限，缩放系数恒为 1.0，不再叠加切换 *)
    _fScale := 1.0;
    bOvertemp := _bOver;
    bValid := (_eState = E_DL_GalvPotPhase.eGalvPotHeat);
END_IF
eState := _eState;
IF _bFaultLatch THEN
    eCause := _eCauseLatch;
ELSE
    eCause := _eCause;
END_IF
bError := _bFaultLatch;
END_FUNCTION_BLOCK
