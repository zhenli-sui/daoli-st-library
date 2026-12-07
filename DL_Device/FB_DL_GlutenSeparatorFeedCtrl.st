(*
  FB_DL_GlutenSeparatorFeedCtrl — 麸质分离机（卧螺）进料量随差转速联动单环，含螺旋扭矩 PI 修正
  分类：DL_Device | 复杂度：C2 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：进料基准 12.0 m3/h，差转速 3200 r/min，基准差转速 3000 r/min，联动系数 0.25
                → 差速偏差比 = (3200-3000)/3000 = 0.06667
                → 联动给定 = 12.0 * (1 + 0.25*0.06667) = 12.0 * 1.01667 = 12.20 m3/h
                → 扭矩偏差 4.0 %，Kp=0.02 (m3/h)/% → 修正 +0.08 → 输出 12.28 m3/h
  输出语义声明（R191）：bEnable=FALSE 或故障时 fFeedCmd 降级为 0.0 m3/h（停止进料，安全侧）
*)
TYPE E_DL_GlutenFeedState :
(
    eIdle  := 0,                             (* 未使能：进料归零、积分清零 / Disabled *)
    eRun   := 10,                            (* 联动进料运行 / Ratio feed running *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_GlutenFeedCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：基准/系数/量程/周期越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_GlutenSeparatorFeedCtrl
VAR_INPUT
    fDiffSpeed  : REAL := 3200.0;            (* 卧螺差转速实测 [r/min] / Bowl scroll differential speed *)
    fDiffRef    : REAL := 3000.0;            (* 差转速基准 [r/min] / Differential speed reference *)
    fFeedBase   : REAL := 12.0;              (* 进料基准流量 [m3/h] / Base feed flow *)
    fKdiff      : REAL := 0.25;              (* 差速联动系数 [-] / Differential speed coupling gain *)
    fTorqueMeas : REAL := 0.0;               (* 螺旋扭矩偏差实测 [%] / Scroll torque deviation *)
    fKp         : REAL := 0.02;              (* 扭矩修正比例增益 [(m3/h)/%] / Torque trim gain *)
    fKi         : REAL := 0.002;             (* 扭矩修正积分增益 [(m3/h)/(%*s)] / Torque trim integral gain *)
    fFeedMin    : REAL := 0.0;               (* 进料量下限 [m3/h] / Feed lower limit *)
    fFeedMax    : REAL := 20.0;              (* 进料量上限 [m3/h] / Feed upper limit *)
    fDtSec      : REAL := 0.1;               (* 任务采样周期 [s] / Task sampling period *)
    bEnable     : BOOL := TRUE;              (* 闭环使能 [-] / Loop enable *)
    bReset      : BOOL := FALSE;             (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fFeedCmd    : REAL;                      (* 进料量指令 [m3/h] / Feed flow command *)
    fFeedSp     : REAL;                      (* 差速联动给定（修正前）[m3/h] / Ratio setpoint before trim *)
    fTorqueErr  : REAL;                      (* 扭矩偏差 [%] / Torque deviation *)
    fIntAcc     : REAL;                      (* 扭矩修正积分量 [%*s] / Trim integral accumulator *)
    bSat        : BOOL;                      (* 输出已达限幅边界 [-] / Output at limit *)
    bValid      : BOOL;                      (* 输出有效 [-] / Output valid *)
    eState      : E_DL_GlutenFeedState;      (* 状态出口 [-] / State outlet *)
    eCause      : E_DL_GlutenFeedCause;      (* 故障成因出口 [-] / Fault cause outlet *)
    bError      : BOOL;                      (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState   : E_DL_GlutenFeedState := E_DL_GlutenFeedState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause   : E_DL_GlutenFeedCause := E_DL_GlutenFeedCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault   : BOOL;                        (* 故障锁存位 / Latched fault *)
    _bCfgBad  : BOOL;                        (* 组态非法当拍量 / Illegal config this scan *)
    _bFin     : BOOL;                        (* 入参有限性当拍量 / Input finiteness *)
    rtReset   : R_TRIG;                      (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fRatio   : REAL;                        (* 差速偏差比 [-] / Differential deviation ratio *)
    _fSp      : REAL;                        (* 联动给定中间量 [m3/h] / Ratio setpoint intermediate *)
    _fTrim    : REAL;                        (* 扭矩修正量 [m3/h] / Torque trim *)
    _fIntAcc  : REAL;                        (* 积分内部量 [%*s] / Integral internal *)
    _fRaw     : REAL;                        (* 未限幅输出 [m3/h] / Unclamped output *)
    _fOut     : REAL;                        (* 限幅后候选 [m3/h] / Clamped candidate *)
END_VAR
VAR CONSTANT
    GSF_EPS      : REAL := 1.0E-6;           (* 实数容差 [-] / Epsilon *)
    GSF_PCT_BASE : REAL := 100.0;            (* 百分比基数 [%] / Percent base *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fDiffSpeed <> fDiffSpeed) OR ((fDiffSpeed - fDiffSpeed) <> (fDiffSpeed - fDiffSpeed)) THEN
    _bFin := FALSE;                                                              (* 差转速非有限 / Non-finite differential speed *)
END_IF
IF (fDiffRef <> fDiffRef) OR ((fDiffRef - fDiffRef) <> (fDiffRef - fDiffRef)) THEN
    _bFin := FALSE;                                                              (* 差速基准非有限 / Non-finite reference *)
END_IF
IF (fFeedBase <> fFeedBase) OR ((fFeedBase - fFeedBase) <> (fFeedBase - fFeedBase)) THEN
    _bFin := FALSE;                                                              (* 进料基准非有限 / Non-finite base flow *)
END_IF
IF (fKdiff <> fKdiff) OR ((fKdiff - fKdiff) <> (fKdiff - fKdiff)) THEN
    _bFin := FALSE;                                                              (* 联动系数非有限 / Non-finite coupling gain *)
END_IF
IF (fTorqueMeas <> fTorqueMeas) OR ((fTorqueMeas - fTorqueMeas) <> (fTorqueMeas - fTorqueMeas)) THEN
    _bFin := FALSE;                                                              (* 扭矩偏差非有限 / Non-finite torque *)
END_IF
IF (fKp <> fKp) OR ((fKp - fKp) <> (fKp - fKp)) THEN
    _bFin := FALSE;                                                              (* 修正比例增益非有限 / Non-finite Kp *)
END_IF
IF (fKi <> fKi) OR ((fKi - fKi) <> (fKi - fKi)) THEN
    _bFin := FALSE;                                                              (* 修正积分增益非有限 / Non-finite Ki *)
END_IF
IF (fFeedMin <> fFeedMin) OR ((fFeedMin - fFeedMin) <> (fFeedMin - fFeedMin)) THEN
    _bFin := FALSE;                                                              (* 下限非有限 / Non-finite lower limit *)
END_IF
IF (fFeedMax <> fFeedMax) OR ((fFeedMax - fFeedMax) <> (fFeedMax - fFeedMax)) THEN
    _bFin := FALSE;                                                              (* 上限非有限 / Non-finite upper limit *)
END_IF
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fFeedMax - fFeedMin) <= GSF_EPS)                                   (* 量程颠倒 / Range inversion *)
            OR (fDiffRef <= GSF_EPS)                                             (* 差速基准须为正（分母） / Positive reference *)
            OR (fFeedBase <= GSF_EPS)                                            (* 进料基准须为正 / Positive base flow *)
            OR (fDtSec <= GSF_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fKdiff < 0.0) OR (fKp < 0.0) OR (fKi < 0.0)                       (* 增益负域闸 / Negative gain *)
            OR (fTorqueMeas < -GSF_PCT_BASE) OR (fTorqueMeas > GSF_PCT_BASE);     (* 扭矩偏差率区间闸 / Torque range *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清给定 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [%*s] / Clear integral *)
    _fRatio := 0.0;                                                              (* 清差速比 [-] / Clear ratio *)
    _fSp := 0.0;                                                                 (* 清联动给定 [m3/h] / Clear setpoint *)
    _fTrim := 0.0;                                                               (* 清修正量 [m3/h] / Clear trim *)
    _fOut := 0.0;                                                                (* 清输出候选 [m3/h] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_GlutenFeedCause.eNone;                                       (* 清成因 / Clear cause *)
    _eState := E_DL_GlutenFeedState.eIdle;                                       (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_GlutenFeedCause.eCfgIllegal;                             (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_GlutenFeedCause.eNonFinite;                              (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_GlutenFeedState.eFault;                                      (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_GlutenFeedState.eIdle:                                                  (* 未使能：进料归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [%*s] / Clear integral *)
        _fRatio := 0.0;                                                          (* 清差速比 [-] / Clear ratio *)
        _fSp := 0.0;                                                             (* 清联动给定 [m3/h] / Clear setpoint *)
        _fTrim := 0.0;                                                           (* 清修正量 [m3/h] / Clear trim *)
        _fOut := 0.0;                                                            (* 输出候选归零 [m3/h] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_GlutenFeedState.eRun;                                (* 进入联动（带闸位复检） / Enter run *)
        END_IF
    E_DL_GlutenFeedState.eRun:                                                   (* 差速联动 + 扭矩 PI 修正 + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_GlutenFeedState.eIdle;                               (* 撤使能回空闲 / Back to idle *)
        ELSE
            _fRatio := (fDiffSpeed - fDiffRef) / fDiffRef;                       (* 差速偏差比 [-] / Differential ratio *)
            _fSp := fFeedBase * (1.0 + fKdiff * _fRatio);                        (* 联动给定 [m3/h] / Ratio setpoint *)
            _fTrim := fKp * fTorqueMeas + fKi * _fIntAcc;                        (* 扭矩修正量 [m3/h] / Torque trim *)
            _fRaw := _fSp + _fTrim;                                              (* 未限幅输出 [m3/h] / Raw output *)
            IF (_fRaw > fFeedMin) AND (_fRaw < fFeedMax) THEN
                _fIntAcc := _fIntAcc + fTorqueMeas * fDtSec;                     (* 未饱和才积分（抗饱和） / Conditional integration *)
            END_IF
            _fTrim := fKp * fTorqueMeas + fKi * _fIntAcc;                        (* 用更新积分重算修正 [m3/h] / Recompute trim *)
            _fRaw := _fSp + _fTrim;                                              (* 重算未限幅输出 [m3/h] / Recompute raw *)
            IF _fRaw < fFeedMin THEN
                _fOut := fFeedMin;                                               (* 下限饱和 [m3/h] / Lower saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSIF _fRaw > fFeedMax THEN
                _fOut := fFeedMax;                                               (* 上限饱和 [m3/h] / Upper saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSE
                _fOut := _fRaw;                                                  (* 区间内直通 [m3/h] / Pass through *)
            END_IF
        END_IF
    E_DL_GlutenFeedState.eFault:                                                 (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_GlutenFeedState.eFault;                                  (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_GlutenFeedCause.ePhaseBad;                               (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                                             (* 差速比非有限 / Non-finite ratio *)
    _eCause := E_DL_GlutenFeedCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fSp <> _fSp) OR ((_fSp - _fSp) <> (_fSp - _fSp)) THEN
    _bFault := TRUE;                                                             (* 联动给定非有限 / Non-finite setpoint *)
    _eCause := E_DL_GlutenFeedCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fTrim <> _fTrim) OR ((_fTrim - _fTrim) <> (_fTrim - _fTrim)) THEN
    _bFault := TRUE;                                                             (* 修正量非有限 / Non-finite trim *)
    _eCause := E_DL_GlutenFeedCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_GlutenFeedCause.eOutBad;                                     (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fFeedMin) OR (_fOut > fFeedMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_GlutenFeedCause.eOutBad;                                     (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fFeedCmd := 0.0;                                                             (* 安全侧：停止进料字面量 / Safe stop literal *)
    fFeedSp := 0.0;                                                              (* 安全侧：给定出口写字面量 / Safe literal *)
    fTorqueErr := 0.0;                                                           (* 安全侧：扭矩出口写字面量 / Safe literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fFeedCmd := _fOut;                                                           (* 进料量指令 [m3/h] / Feed command *)
    fFeedSp := _fSp;                                                             (* 联动给定 [m3/h] / Ratio setpoint *)
    fTorqueErr := fTorqueMeas;                                                   (* 扭矩偏差回读 [%] / Torque readback *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [%*s] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_GlutenFeedState.eFault) THEN
    _eState := E_DL_GlutenFeedState.eFault;                                      (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
