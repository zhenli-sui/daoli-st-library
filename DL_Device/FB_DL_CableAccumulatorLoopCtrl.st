(*
  FB_DL_CableAccumulatorLoopCtrl — 储线器张力臂位置单环，换盘不停车缓冲
  分类：DL_Device | 复杂度：C2 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：张力臂位置实测 45.0 %，位置设定 50.0 %，Kp=1.5 %/%，Ki=0.05 %/(%*s)，Dt=0.05 s
                → 偏差 = +5.0 % → 比例项 = 7.5 %
                → 积分项（稳态累计 100 %*s）= 0.05*100 = 5.0 % → 未限幅输出 12.5 %
                → 换盘缓冲相 bSplicing=TRUE 时输出冻结在进入相时的持留值（不停车缓冲）
  换盘缓冲说明：eSplice 相内保持进入相当拍的输出不变（张力臂按储线量自由漂移），
                换盘完成（bSplicing 落）即回 eRun 恢复闭环，臂位越限超时则锁存故障
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（储线电机停转，安全侧）
*)
TYPE E_DL_AccumLoopState :
(
    eIdle   := 0,                            (* 未使能：输出归零、积分清零 / Disabled *)
    eRun    := 10,                           (* 臂位闭环运行 / Loop running *)
    eSplice := 20,                           (* 换盘缓冲相：输出持留 / Splicing buffer *)
    eFault  := 90                            (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_AccumLoopCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益/臂位阈值越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eSpliceTimeout := 3,                     (* 换盘超时 / Splice timeout *)
    eOutBad    := 4,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 5                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_CableAccumulatorLoopCtrl
VAR_INPUT
    fArmPos    : REAL := 0.0;                (* 张力臂位置实测 [%] / Dancer arm position *)
    fArmPosSp  : REAL := 50.0;               (* 张力臂位置设定 [%] / Position setpoint *)
    fKp        : REAL := 1.5;                (* 比例增益 [% per %] / Proportional gain *)
    fKi        : REAL := 0.05;               (* 积分增益 [%/(%*s)] / Integral gain *)
    fOutMin    : REAL := 0.0;                (* 储线电机输出下限 [%] / Output lower limit *)
    fOutMax    : REAL := 100.0;              (* 储线电机输出上限 [%] / Output upper limit *)
    fArmHiAlarm : REAL := 95.0;              (* 臂位高位报警阈 [%] / High position alarm *)
    fArmLoAlarm : REAL := 5.0;               (* 臂位低位报警阈 [%] / Low position alarm *)
    fDtSec     : REAL := 0.05;               (* 任务采样周期 [s] / Task sampling period *)
    bSplicing  : BOOL := FALSE;              (* 换盘进行中（TRUE=缓冲模式）[-] / Splicing in progress *)
    bEnable    : BOOL := TRUE;               (* 闭环使能 [-] / Loop enable *)
    bReset     : BOOL := FALSE;              (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    tSpliceTimeout : TIME := T#20S;          (* 换盘超时，域 > 0 [s] / Splice timeout *)
END_VAR
VAR_OUTPUT
    fOut       : REAL;                       (* 储线电机输出指令 [%] / Accumulator drive command *)
    fErr       : REAL;                       (* 臂位偏差（设定减实测）[%] / Position error *)
    fIntAcc    : REAL;                       (* 积分累计量 [%*s] / Integral accumulator *)
    fHoldOut   : REAL;                       (* 换盘相持留输出 [%] / Held output during splice *)
    bArmAlarm  : BOOL;                       (* 臂位越限报警（电平）[-] / Arm position alarm *)
    bSat       : BOOL;                       (* 输出已达限幅边界 [-] / Output at limit *)
    bValid     : BOOL;                       (* 输出有效 [-] / Output valid *)
    eState     : E_DL_AccumLoopState;        (* 状态出口 [-] / State outlet *)
    eCause     : E_DL_AccumLoopCause;        (* 故障成因出口 [-] / Fault cause outlet *)
    bError     : BOOL;                       (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState   : E_DL_AccumLoopState := E_DL_AccumLoopState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause   : E_DL_AccumLoopCause := E_DL_AccumLoopCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault   : BOOL;                        (* 故障锁存位 / Latched fault *)
    _bCfgBad  : BOOL;                        (* 组态非法当拍量 / Illegal config this scan *)
    _bFin     : BOOL;                        (* 入参有限性当拍量 / Input finiteness *)
    _bArmBad  : BOOL;                        (* 臂位越限当拍量 / Arm out of limits *)
    rtReset   : R_TRIG;                      (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonSplice : TON;                         (* 换盘超时定时器，段 0 无条件刷新 / Splice timer *)
    _fIntAcc  : REAL;                        (* 积分内部量 [%*s] / Integral internal *)
    _fErr     : REAL;                        (* 偏差内部量 [%] / Error internal *)
    _fP       : REAL;                        (* 比例项 [%] / Proportional term *)
    _fI       : REAL;                        (* 积分项 [%] / Integral term *)
    _fRaw     : REAL;                        (* 未限幅输出 [%] / Unclamped output *)
    _fOut     : REAL;                        (* 限幅后候选 [%] / Clamped candidate *)
    _fHold    : REAL;                        (* 换盘持留值 [%] / Held output value *)
END_VAR
VAR CONSTANT
    CAL_PCT   : REAL := 100.0;               (* 百分比基数 [%] / Percent base *)
    CAL_EPS   : REAL := 1.0E-6;              (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fArmPos <> fArmPos) OR ((fArmPos - fArmPos) <> (fArmPos - fArmPos)) THEN
    _bFin := FALSE;                                                              (* 臂位非有限 / Non-finite arm position *)
END_IF
IF (fArmPosSp <> fArmPosSp) OR ((fArmPosSp - fArmPosSp) <> (fArmPosSp - fArmPosSp)) THEN
    _bFin := FALSE;                                                              (* 位置设定非有限 / Non-finite setpoint *)
END_IF
IF (fKp <> fKp) OR ((fKp - fKp) <> (fKp - fKp)) THEN
    _bFin := FALSE;                                                              (* 比例增益非有限 / Non-finite Kp *)
END_IF
IF (fKi <> fKi) OR ((fKi - fKi) <> (fKi - fKi)) THEN
    _bFin := FALSE;                                                              (* 积分增益非有限 / Non-finite Ki *)
END_IF
IF (fOutMin <> fOutMin) OR ((fOutMin - fOutMin) <> (fOutMin - fOutMin)) THEN
    _bFin := FALSE;                                                              (* 下限非有限 / Non-finite lower limit *)
END_IF
IF (fOutMax <> fOutMax) OR ((fOutMax - fOutMax) <> (fOutMax - fOutMax)) THEN
    _bFin := FALSE;                                                              (* 上限非有限 / Non-finite upper limit *)
END_IF
IF (fArmHiAlarm <> fArmHiAlarm) OR ((fArmHiAlarm - fArmHiAlarm) <> (fArmHiAlarm - fArmHiAlarm)) THEN
    _bFin := FALSE;                                                              (* 高位阈非有限 / Non-finite high limit *)
END_IF
IF (fArmLoAlarm <> fArmLoAlarm) OR ((fArmLoAlarm - fArmLoAlarm) <> (fArmLoAlarm - fArmLoAlarm)) THEN
    _bFin := FALSE;                                                              (* 低位阈非有限 / Non-finite low limit *)
END_IF
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fOutMax - fOutMin) <= CAL_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= CAL_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (tSpliceTimeout <= T#0MS)                                         (* 换盘超时须为正 / Positive splice timeout *)
            OR (fKp < 0.0) OR (fKi < 0.0)                                        (* 增益负域闸 / Negative gain *)
            OR (fArmLoAlarm < 0.0) OR (fArmHiAlarm > CAL_PCT)                    (* 报警阈值区间 / Alarm limits *)
            OR (fArmHiAlarm <= fArmLoAlarm);                                     (* 高低阈值须有序 / Ordered limits *)
_bArmBad := (fArmPos > fArmHiAlarm) OR (fArmPos < fArmLoAlarm);                  (* 臂位越限当拍判据 / Arm out of limits *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
tonSplice(IN := (_eState = E_DL_AccumLoopState.eSplice) AND (NOT _bFault), PT := tSpliceTimeout);  (* 换盘超时窗无条件刷新 / Splice window *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)
bArmAlarm := FALSE;                                                              (* 报警位预清 / Preset alarm *)

(* 段 2：复位沿处理（作用域：清积分 + 清持留值 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [%*s] / Clear integral *)
    _fHold := 0.0;                                                               (* 清换盘持留值 [%] / Clear held value *)
    _fErr := 0.0;                                                                (* 清偏差 [%] / Clear error *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_AccumLoopCause.eNone;                                        (* 清成因 / Clear cause *)
    _eState := E_DL_AccumLoopState.eIdle;                                        (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_AccumLoopCause.eCfgIllegal;                              (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_AccumLoopCause.eNonFinite;                               (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_AccumLoopState.eFault;                                       (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：换盘超时锁存（缓冲相驻留过久，储线耗尽） *)
IF tonSplice.Q AND (_eState = E_DL_AccumLoopState.eSplice) AND (NOT _bFault) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_AccumLoopCause.eSpliceTimeout;                               (* 归因：换盘超时 / Splice timeout *)
    _eState := E_DL_AccumLoopState.eFault;                                       (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_AccumLoopState.eIdle:                                                   (* 未使能：输出归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [%*s] / Clear integral *)
        _fErr := 0.0;                                                            (* 偏差归零 [%] / Zero error *)
        _fHold := 0.0;                                                           (* 持留值归零 [%] / Zero held value *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_AccumLoopState.eRun;                                 (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_AccumLoopState.eRun:                                                    (* 臂位闭环 PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_AccumLoopState.eIdle;                                (* 撤使能回空闲 / Back to idle *)
        ELSIF bSplicing THEN
            _fHold := _fOut;                                                     (* 进入缓冲前锁存当拍输出（不停车） / Freeze output *)
            _eState := E_DL_AccumLoopState.eSplice;                              (* 迁换盘缓冲相 / To splice *)
        ELSE
            _fErr := fArmPosSp - fArmPos;                                        (* 臂位偏差 [%] / Position error *)
            _fP := fKp * _fErr;                                                  (* 比例项 [%] / P term *)
            _fI := fKi * _fIntAcc;                                               (* 积分项（更新前累计）[%] / I term *)
            _fRaw := _fP + _fI;                                                  (* 未限幅输出 [%] / Raw output *)
            IF (_fRaw > fOutMin) AND (_fRaw < fOutMax) THEN
                _fIntAcc := _fIntAcc + _fErr * fDtSec;                           (* 未饱和才积分（抗饱和） / Conditional integration *)
            END_IF
            _fI := fKi * _fIntAcc;                                               (* 重算积分项 [%] / Recompute I *)
            _fRaw := _fP + _fI;                                                  (* 重算未限幅输出 [%] / Recompute raw *)
            IF _fRaw < fOutMin THEN
                _fOut := fOutMin;                                                (* 下限饱和 [%] / Lower saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSIF _fRaw > fOutMax THEN
                _fOut := fOutMax;                                                (* 上限饱和 [%] / Upper saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSE
                _fOut := _fRaw;                                                  (* 区间内直通 [%] / Pass through *)
            END_IF
        END_IF
    E_DL_AccumLoopState.eSplice:                                                 (* 换盘缓冲：输出持留，不动积分 *)
        _fOut := _fHold;                                                         (* 输出保持进入相时的值 [%] / Hold output *)
        _fErr := fArmPosSp - fArmPos;                                            (* 偏差继续刷新供诊断 [%] / Keep error fresh *)
        IF NOT bEnable THEN
            _eState := E_DL_AccumLoopState.eIdle;                                (* 撤使能回空闲 / Back to idle *)
        ELSIF NOT bSplicing THEN
            _eState := E_DL_AccumLoopState.eRun;                                 (* 换盘完成即恢复闭环 / Back to run *)
        END_IF
    E_DL_AccumLoopState.eFault:                                                  (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_AccumLoopState.eFault;                                   (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_AccumLoopCause.ePhaseBad;                                (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 6：中间量与出口非有限复检（R19 三集合） *)
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_AccumLoopCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分非有限 / Non-finite integral *)
    _eCause := E_DL_AccumLoopCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_AccumLoopCause.eOutBad;                                      (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_AccumLoopCause.eOutBad;                                      (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 7：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：储线电机停转字面量 / Safe stop literal *)
    fErr := 0.0;                                                                 (* 安全侧：偏差出口写字面量 / Safe literal *)
    fHoldOut := 0.0;                                                             (* 安全侧：持留值出口写字面量 / Safe literal *)
    bArmAlarm := FALSE;                                                          (* 安全侧：报警位撤销 / Alarm cleared *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 储线电机指令 [%] / Accumulator command *)
    fErr := _fErr;                                                               (* 臂位偏差 [%] / Position error *)
    fHoldOut := _fHold;                                                          (* 换盘持留值 [%] / Held value *)
    bArmAlarm := _bArmBad;                                                       (* 臂位越限报警（电平） / Arm alarm *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [%*s] / Integral outlet *)

(* 段 8：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_AccumLoopState.eFault) THEN
    _eState := E_DL_AccumLoopState.eFault;                                       (* 补迁故障相 / Force fault *)
END_IF

(* 段 9：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
