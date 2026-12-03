(*
  FB_DL_MdfMatformerMatHeightCtrl — 铺装机板坯高度单环 PI，含纤维喂料量到铺装带速的前馈联动
  分类：DL_Process | 复杂度：C2 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：纤维喂料 3000 kg/h（绝干），湿坯定量 14.5 kg/m2，铺装带宽 2.6 m
                → 前馈带速 = 3000/(14.5*2.6)/60 = 79.58 m/h ÷ 60 = 1.326 m/min
                → 高度设定 180 mm，实测 172 mm，Kp=0.02 (m/min)/mm → 偏差 8 mm → 比例 +0.16 m/min
                → 输出 = 1.326 + 0.16 = 1.486 m/min（落在 [0.2, 6.0]）
  输出语义声明（R191）：bEnable=FALSE 或故障时 fBeltSpeedCmd 降级为 0.0 m/min（铺装带停，安全侧）
*)
TYPE E_DL_MatHeightState :
(
    eIdle  := 0,                             (* 未使能：带速归零、积分清零 / Disabled *)
    eRun   := 10,                            (* 高度闭环运行 / Height loop running *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_MatHeightCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益/几何量越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_MdfMatformerMatHeightCtrl
VAR_INPUT
    fHeightMeas   : REAL := 0.0;             (* 板坯高度实测 [mm] / Measured mat height *)
    fHeightSp     : REAL := 180.0;           (* 板坯高度设定 [mm] / Mat height setpoint *)
    fFiberFeedKgH : REAL := 3000.0;          (* 纤维喂料量（绝干）[kg/h] / Oven-dry fibre feed rate *)
    fMatWeightWet : REAL := 14.5;            (* 湿坯定量 [kg/m2] / Wet mat weight per area *)
    fBeltWidth    : REAL := 2.6;             (* 铺装带有效宽度 [m] / Forming belt width *)
    fKp           : REAL := 0.02;            (* 比例增益 [(m/min)/mm] / Proportional gain *)
    fKi           : REAL := 0.002;           (* 积分增益 [(m/min)/(mm*s)] / Integral gain *)
    fBeltMin      : REAL := 0.2;             (* 带速下限 [m/min] / Belt speed lower limit *)
    fBeltMax      : REAL := 6.0;             (* 带速上限 [m/min] / Belt speed upper limit *)
    fDtSec        : REAL := 0.1;             (* 任务采样周期 [s] / Task sampling period *)
    bEnable       : BOOL := TRUE;            (* 闭环使能 [-] / Loop enable *)
    bReset        : BOOL := FALSE;           (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fBeltSpeedCmd : REAL;                    (* 铺装带速指令 [m/min] / Belt speed command *)
    fFf           : REAL;                    (* 喂料前馈分量 [m/min] / Feedforward component *)
    fErr          : REAL;                    (* 高度偏差（设定减实测）[mm] / Height error *)
    fIntAcc       : REAL;                    (* 积分累计量 [mm*s] / Integral accumulator *)
    bSat          : BOOL;                    (* 输出已达限幅边界 [-] / Output at limit *)
    bValid        : BOOL;                    (* 输出有效 [-] / Output valid *)
    eState        : E_DL_MatHeightState;     (* 状态出口 [-] / State outlet *)
    eCause        : E_DL_MatHeightCause;     (* 故障成因出口 [-] / Fault cause outlet *)
    bError        : BOOL;                    (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState  : E_DL_MatHeightState := E_DL_MatHeightState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause  : E_DL_MatHeightCause := E_DL_MatHeightCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault  : BOOL;                         (* 故障锁存位 / Latched fault *)
    _bCfgBad : BOOL;                         (* 组态非法当拍量 / Illegal config this scan *)
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness *)
    _bLoopCalc : BOOL;                       (* 本拍闭环已计算标志（单拍量，段 1 预清） / Loop computed this scan *)
    rtReset  : R_TRIG;                       (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc : REAL;                         (* 积分内部量 [mm*s] / Integral internal *)
    _fMassPerM : REAL;                       (* 单位长度湿坯质量 [kg/m] / Mass per metre intermediate *)
    _fFf     : REAL;                         (* 前馈分量中间量 [m/min] / Feedforward intermediate *)
    _fErr    : REAL;                         (* 偏差内部量 [mm] / Error internal *)
    _fP      : REAL;                         (* 比例项 [m/min] / Proportional term *)
    _fI      : REAL;                         (* 积分项 [m/min] / Integral term *)
    _fRaw    : REAL;                         (* 未限幅输出 [m/min] / Unclamped output *)
    _fOut    : REAL;                         (* 限幅后候选 [m/min] / Clamped candidate *)
END_VAR
VAR CONSTANT
    MMH_SEC_PER_HOUR : REAL := 3600.0;       (* 小时转秒基数 [s/h] / Seconds per hour *)
    MMH_EPS   : REAL := 1.0E-6;              (* 实数容差 [-] / Epsilon *)
    MMH_HGT_MAX : REAL := 600.0;             (* 板坯高度可表上限 [mm] / Height ceiling *)

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fHeightMeas <> fHeightMeas) OR ((fHeightMeas - fHeightMeas) <> (fHeightMeas - fHeightMeas)) THEN
    _bFin := FALSE;                                                              (* 高度实测非有限 / Non-finite measurement *)
END_IF
IF (fHeightSp <> fHeightSp) OR ((fHeightSp - fHeightSp) <> (fHeightSp - fHeightSp)) THEN
    _bFin := FALSE;                                                              (* 高度设定非有限 / Non-finite setpoint *)
END_IF
IF (fFiberFeedKgH <> fFiberFeedKgH) OR ((fFiberFeedKgH - fFiberFeedKgH) <> (fFiberFeedKgH - fFiberFeedKgH)) THEN
    _bFin := FALSE;                                                              (* 喂料量非有限 / Non-finite feed rate *)
END_IF
IF (fMatWeightWet <> fMatWeightWet) OR ((fMatWeightWet - fMatWeightWet) <> (fMatWeightWet - fMatWeightWet)) THEN
    _bFin := FALSE;                                                              (* 湿坯定量非有限 / Non-finite mat weight *)
END_IF
IF (fBeltWidth <> fBeltWidth) OR ((fBeltWidth - fBeltWidth) <> (fBeltWidth - fBeltWidth)) THEN
    _bFin := FALSE;                                                              (* 带宽非有限 / Non-finite belt width *)
END_IF
IF (fKp <> fKp) OR ((fKp - fKp) <> (fKp - fKp)) THEN
    _bFin := FALSE;                                                              (* 比例增益非有限 / Non-finite Kp *)
END_IF
IF (fKi <> fKi) OR ((fKi - fKi) <> (fKi - fKi)) THEN
    _bFin := FALSE;                                                              (* 积分增益非有限 / Non-finite Ki *)
END_IF
IF (fBeltMin <> fBeltMin) OR ((fBeltMin - fBeltMin) <> (fBeltMin - fBeltMin)) THEN
    _bFin := FALSE;                                                              (* 下限非有限 / Non-finite lower limit *)
END_IF
IF (fBeltMax <> fBeltMax) OR ((fBeltMax - fBeltMax) <> (fBeltMax - fBeltMax)) THEN
    _bFin := FALSE;                                                              (* 上限非有限 / Non-finite upper limit *)
END_IF
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fBeltMax - fBeltMin) <= MMH_EPS)                                   (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= MMH_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fHeightSp <= MMH_EPS) OR (fHeightSp > MMH_HGT_MAX)               (* 高度设定区间 / Height range *)
            OR (fMatWeightWet <= MMH_EPS) OR (fBeltWidth <= MMH_EPS)             (* 定量与带宽须为正（除式） / Positive divisors *)
            OR (fFiberFeedKgH <= 0.0)                                            (* 喂料量须为正 / Positive feed rate *)
            OR (fKp < 0.0) OR (fKi < 0.0);                                       (* 增益负域闸 / Negative gain *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)
_bLoopCalc := FALSE;                                                             (* 闭环计算标志预清 / Preset loop-computed flag *)

(* 段 2：复位沿处理（作用域：清积分 + 清前馈 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [mm*s] / Clear integral *)
    _fErr := 0.0;                                                                (* 清偏差 [mm] / Clear error *)
    _fFf := 0.0;                                                                 (* 清前馈 [m/min] / Clear feedforward *)
    _fOut := 0.0;                                                                (* 清输出候选 [m/min] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_MatHeightCause.eNone;                                        (* 清成因 / Clear cause *)
    _eState := E_DL_MatHeightState.eIdle;                                        (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_MatHeightCause.eCfgIllegal;                              (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_MatHeightCause.eNonFinite;                               (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_MatHeightState.eFault;                                       (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_MatHeightState.eIdle:                                                   (* 未使能：带速归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [mm*s] / Clear integral *)
        _fErr := 0.0;                                                            (* 偏差归零 [mm] / Zero error *)
        _fFf := 0.0;                                                             (* 前馈归零 [m/min] / Zero feedforward *)
        _fOut := 0.0;                                                            (* 输出候选归零 [m/min] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_MatHeightState.eRun;                                 (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_MatHeightState.eRun:                                                    (* 喂料前馈 + 高度 PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_MatHeightState.eIdle;                                (* 撤使能回空闲 / Back to idle *)
        ELSE
            _bLoopCalc := TRUE;                                                  (* 本拍执行闭环计算（尾闸量程判仅在此拍生效） / Loop computed this scan *)
            _fMassPerM := fMatWeightWet * fBeltWidth;                            (* 单位长度湿坯质量 [kg/m] / Mass per metre *)
            _fFf := fFiberFeedKgH / _fMassPerM / (MMH_SEC_PER_HOUR / 60.0);      (* 前馈带速 [m/min] / Feedforward belt speed *)
            _fErr := fHeightSp - fHeightMeas;                                    (* 高度偏差 [mm] / Height error *)
            _fP := fKp * _fErr;                                                  (* 比例项 [m/min] / P term *)
            _fI := fKi * _fIntAcc;                                               (* 积分项（更新前累计）[m/min] / I term *)
            _fRaw := _fFf + _fP + _fI;                                           (* 未限幅输出 [m/min] / Raw output *)
            IF (_fRaw > fBeltMin) AND (_fRaw < fBeltMax) THEN
                _fIntAcc := _fIntAcc + _fErr * fDtSec;                           (* 未饱和才积分（抗饱和） / Conditional integration *)
            END_IF
            _fI := fKi * _fIntAcc;                                               (* 重算积分项 [m/min] / Recompute I *)
            _fRaw := _fFf + _fP + _fI;                                           (* 重算未限幅输出 [m/min] / Recompute raw *)
            IF _fRaw < fBeltMin THEN
                _fOut := fBeltMin;                                               (* 下限饱和 [m/min] / Lower saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSIF _fRaw > fBeltMax THEN
                _fOut := fBeltMax;                                               (* 上限饱和 [m/min] / Upper saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSE
                _fOut := _fRaw;                                                  (* 区间内直通 [m/min] / Pass through *)
            END_IF
        END_IF
    E_DL_MatHeightState.eFault:                                                  (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_MatHeightState.eFault;                                   (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_MatHeightCause.ePhaseBad;                                (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fMassPerM <> _fMassPerM) OR ((_fMassPerM - _fMassPerM) <> (_fMassPerM - _fMassPerM)) THEN
    _bFault := TRUE;                                                             (* 单位长度质量非有限 / Non-finite mass per metre *)
    _eCause := E_DL_MatHeightCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fFf <> _fFf) OR ((_fFf - _fFf) <> (_fFf - _fFf)) THEN
    _bFault := TRUE;                                                             (* 前馈非有限 / Non-finite feedforward *)
    _eCause := E_DL_MatHeightCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_MatHeightCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_MatHeightCause.eOutBad;                                      (* 归因：出口非有限 / Bad outlet *)
END_IF
(* 量程判仅对「本拍闭环计算出的候选」生效：eIdle 安全侧清零 0.0 与 eIdle→eRun 首拍（尚未计算）均非越限 *)
IF (NOT _bFault) AND _bLoopCalc AND ((_fOut < fBeltMin) OR (_fOut > fBeltMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_MatHeightCause.eOutBad;                                      (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fBeltSpeedCmd := 0.0;                                                        (* 安全侧：铺装带停字面量 / Safe stop literal *)
    fFf := 0.0;                                                                  (* 安全侧：前馈出口写字面量 / Safe literal *)
    fErr := 0.0;                                                                 (* 安全侧：偏差出口写字面量 / Safe literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fBeltSpeedCmd := _fOut;                                                      (* 铺装带速指令 [m/min] / Belt speed command *)
    fFf := _fFf;                                                                 (* 前馈分量 [m/min] / Feedforward outlet *)
    fErr := _fErr;                                                               (* 高度偏差 [mm] / Height error *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [mm*s] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_MatHeightState.eFault) THEN
    _eState := E_DL_MatHeightState.eFault;                                       (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
