(*
  FB_DL_SliverCardingFeedCtrl — 梳棉机给棉罗拉单环 PID（以棉层厚度反馈整定给棉线速）
  分类：DL_Algo | 复杂度：C2 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：设定 4.0 mm，实测 3.8 mm，Kp=2.0，Ki=0.5，Dt=0.01 s，积分稳态 5.0 mm/s
                → 偏差 = +0.2 mm → 比例项 = 2.0*0.2 = 0.4 m/min
                → 积分项 = 0.5*5.0 = 2.5 m/min → 未限幅输出 = 2.9 m/min
                → 落于 [0.5, 12.0] 区间 → 出口 2.9 m/min
  输出语义声明（R191）：bEnable=FALSE 或故障锁存时，fOut 降级为 0.0 m/min（停给棉，安全侧越权低于 fOutMin）
*)
TYPE E_DL_SliverFeedState :
(
    eIdle  := 0,                             (* 未使能：输出归零、积分清零 / Disabled *)
    eRun   := 10,                            (* 闭环运行 / Closed-loop running *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_SliverFeedCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量或出口非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限 / Non-finite outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_SliverCardingFeedCtrl
VAR_INPUT
    fThickMeas : REAL := 0.0;                (* 棉层厚度实测 [mm] / Measured lap thickness *)
    fThickSp   : REAL := 4.0;                (* 棉层厚度设定 [mm] / Thickness setpoint *)
    fKp        : REAL := 2.0;                (* 比例增益 [m/min per mm] / Proportional gain *)
    fKi        : REAL := 0.5;                (* 积分增益 [(m/min)/(mm*s)] / Integral gain *)
    fKd        : REAL := 0.0;                (* 微分增益 [(m/min)/(mm/s)] / Derivative gain *)
    fOutMin    : REAL := 0.5;                (* 给棉线速下限 [m/min] / Output lower limit *)
    fOutMax    : REAL := 12.0;               (* 给棉线速上限 [m/min] / Output upper limit *)
    fDtSec     : REAL := 0.01;               (* 任务采样周期 [s] / Task sampling period *)
    bEnable    : BOOL := TRUE;               (* 闭环使能 [-] / Loop enable *)
    bReset     : BOOL := FALSE;              (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut   : REAL;                           (* 给棉罗拉线速指令 [m/min] / Feed roller speed command *)
    fErr   : REAL;                           (* 厚度偏差（设定减实测）[mm] / Thickness error *)
    fIntAcc : REAL;                          (* 积分累计量 [mm*s] / Integral accumulator *)
    bSat   : BOOL;                           (* 输出已达限幅边界 [-] / Output at limit *)
    bValid : BOOL;                           (* 输出有效 [-] / Output valid *)
    eState : E_DL_SliverFeedState;            (* 状态出口 [-] / State outlet *)
    eCause : E_DL_SliverFeedCause;            (* 故障成因出口 [-] / Fault cause outlet *)
    bError : BOOL;                           (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState  : E_DL_SliverFeedState := E_DL_SliverFeedState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause  : E_DL_SliverFeedCause := E_DL_SliverFeedCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault  : BOOL;                         (* 故障锁存位 / Latched fault *)
    _bCfgBad : BOOL;                         (* 组态非法当拍量 / Illegal config this scan *)
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness this scan *)
    _bInit   : BOOL;                         (* 微分基准初始化标志 / Derivative baseline init flag *)
    rtReset  : R_TRIG;                       (* 复位沿实例，段 0 无条件刷新 / Reset edge instance *)
    _fIntAcc : REAL;                         (* 积分累计内部量 [mm*s] / Integral internal *)
    _fErr    : REAL;                         (* 偏差内部量 [mm] / Error internal *)
    _fPrevErr : REAL;                        (* 上拍偏差快照 [mm] / Previous error snapshot *)
    _fDer    : REAL;                         (* 偏差变化率 [mm/s] / Error rate *)
    _fP      : REAL;                         (* 比例项 [m/min] / Proportional term *)
    _fI      : REAL;                         (* 积分项 [m/min] / Integral term *)
    _fD      : REAL;                         (* 微分项 [m/min] / Derivative term *)
    _fRaw    : REAL;                         (* 未限幅输出 [m/min] / Unclamped output *)
    _fOut    : REAL;                         (* 限幅后输出候选 [m/min] / Clamped candidate *)
END_VAR
VAR CONSTANT
    SFC_EPS : REAL := 1.0E-6;                (* 实数容差（周期/量程判据共用）[-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7 / FB50-1） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge every scan *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fThickMeas <> fThickMeas) OR ((fThickMeas - fThickMeas) <> (fThickMeas - fThickMeas)) THEN
    _bFin := FALSE;                                                              (* 实测厚度非有限 / Non-finite measurement *)
END_IF
IF (fThickSp <> fThickSp) OR ((fThickSp - fThickSp) <> (fThickSp - fThickSp)) THEN
    _bFin := FALSE;                                                              (* 设定厚度非有限 / Non-finite setpoint *)
END_IF
IF (fKp <> fKp) OR ((fKp - fKp) <> (fKp - fKp)) THEN
    _bFin := FALSE;                                                              (* 比例增益非有限 / Non-finite Kp *)
END_IF
IF (fKi <> fKi) OR ((fKi - fKi) <> (fKi - fKi)) THEN
    _bFin := FALSE;                                                              (* 积分增益非有限 / Non-finite Ki *)
END_IF
IF (fKd <> fKd) OR ((fKd - fKd) <> (fKd - fKd)) THEN
    _bFin := FALSE;                                                              (* 微分增益非有限 / Non-finite Kd *)
END_IF
IF (fOutMin <> fOutMin) OR ((fOutMin - fOutMin) <> (fOutMin - fOutMin)) THEN
    _bFin := FALSE;                                                              (* 下限非有限 / Non-finite lower limit *)
END_IF
IF (fOutMax <> fOutMax) OR ((fOutMax - fOutMax) <> (fOutMax - fOutMax)) THEN
    _bFin := FALSE;                                                              (* 上限非有限 / Non-finite upper limit *)
END_IF
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fOutMax - fOutMin) <= SFC_EPS)                                     (* 量程颠倒或塌缩 / Range inversion *)
            OR (fDtSec <= SFC_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fKp < 0.0) OR (fKi < 0.0) OR (fKd < 0.0);                        (* 增益负域闸 / Negative gain gate *)

(* 段 1：单拍量预清零（R107：仅单拍标志，不动积分/快照） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation flag *)

(* 段 2：复位沿处理（作用域：清积分 + 清微分基准 + 清故障 + 迁 eIdle，R311 逐项声明） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 / Clear integral *)
    _fPrevErr := 0.0;                                                            (* 清偏差快照 / Clear error snapshot *)
    _bInit := FALSE;                                                             (* 清微分基准标志 / Clear derivative baseline *)
    _fOut := 0.0;                                                                (* 清输出候选 / Clear candidate *)
    _fRaw := 0.0;                                                                (* 清未限幅量 / Clear raw value *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault latch *)
    _eCause := E_DL_SliverFeedCause.eNone;                                       (* 清成因 / Clear cause *)
    _eState := E_DL_SliverFeedState.eIdle;                                       (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（含非有限与组态非法，锁存至复位沿，R189） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_SliverFeedCause.eCfgIllegal;                             (* 归因：组态非法 / Cause: bad config *)
    ELSE
        _eCause := E_DL_SliverFeedCause.eNonFinite;                              (* 归因：非有限入参 / Cause: non-finite *)
    END_IF
    _eState := E_DL_SliverFeedState.eFault;                                      (* 同步迁故障相 / Migrate to fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _eState OF
    E_DL_SliverFeedState.eIdle:                                                  (* 未使能：输出归零并清积分（R20 锁存量零点） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [mm*s] / Clear integral *)
        _fPrevErr := 0.0;                                                        (* 清偏差快照 [mm] / Clear error snapshot *)
        _bInit := FALSE;                                                         (* 清微分基准标志 / Clear baseline flag *)
        _fErr := 0.0;                                                            (* 偏差出口量归零 [mm] / Zero error *)
        _fRaw := 0.0;                                                            (* 未限幅量归零 [m/min] / Zero raw *)
        _fOut := 0.0;                                                            (* 输出候选归零 [m/min] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_SliverFeedState.eRun;                                (* 使能进入闭环（安全相迁移带闸位复检） / Enter run *)
        END_IF
    E_DL_SliverFeedState.eRun:                                                   (* 闭环运行：PI(D) + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_SliverFeedState.eIdle;                               (* 撤使能回未使能相 / Back to idle *)
        ELSE
            _fErr := fThickSp - fThickMeas;                                      (* 厚度偏差 [mm] / Thickness error *)
            IF NOT _bInit THEN
                _fPrevErr := _fErr;                                              (* 首拍对齐微分基准 / First-scan baseline *)
                _bInit := TRUE;                                                  (* 立初始化标志 / Set init flag *)
            END_IF
            _fDer := (_fErr - _fPrevErr) / fDtSec;                               (* 偏差变化率 [mm/s] / Error rate *)
            _fP := fKp * _fErr;                                                  (* 比例项 [m/min] / P term *)
            _fI := fKi * _fIntAcc;                                               (* 积分项（用更新前累计）[m/min] / I term *)
            _fD := fKd * _fDer;                                                  (* 微分项 [m/min] / D term *)
            _fRaw := _fP + _fI + _fD;                                            (* 未限幅输出 [m/min] / Raw output *)
            IF (_fRaw > fOutMin) AND (_fRaw < fOutMax) THEN
                _fIntAcc := _fIntAcc + _fErr * fDtSec;                           (* 仅在未饱和区积分（抗饱和） / Conditional integration *)
            END_IF
            _fPrevErr := _fErr;                                                  (* 快照推进 [mm] / Advance snapshot *)
            _fI := fKi * _fIntAcc;                                               (* 用更新后累计重算积分项 [m/min] / Recompute I *)
            _fRaw := _fP + _fI + _fD;                                            (* 重算未限幅输出 [m/min] / Recompute raw *)
            IF _fRaw < fOutMin THEN
                _fOut := fOutMin;                                                (* 下限饱和 / Lower saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSIF _fRaw > fOutMax THEN
                _fOut := fOutMax;                                                (* 上限饱和 / Upper saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSE
                _fOut := _fRaw;                                                  (* 区间内直通 / Pass through *)
            END_IF
            IF NOT ((_fOut > fOutMin) OR (_fOut < fOutMax)) THEN
                _fOut := fOutMin;                                                (* NaN 兜底：非有限落入字面量安全侧 / NaN fallback *)
            END_IF
        END_IF
    E_DL_SliverFeedState.eFault:                                                 (* 故障相：冻结保持末值，仅复位沿出 *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase fallback *)
        _eState := E_DL_SliverFeedState.eFault;                                  (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_SliverFeedCause.ePhaseBad;                               (* 归因：非法相位 / Cause: bad phase *)
END_CASE

(* 段 5：出口三集合非有限复检（入参 ∪ 中间量 ∪ 出口） *)
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_SliverFeedCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分累计非有限 / Non-finite integral *)
    _eCause := E_DL_SliverFeedCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_SliverFeedCause.eOutBad;                                     (* 归因：出口非有限 / Cause: bad outlet *)
END_IF
IF NOT _bFault THEN
    IF (_fOut < fOutMin) OR (_fOut > fOutMax) THEN
        _bFault := TRUE;                                                         (* 出口越量程 / Outlet out of range *)
        _eCause := E_DL_SliverFeedCause.eOutBad;                                 (* 归因：出口越界 / Cause: bad outlet *)
    END_IF
END_IF

(* 段 6：统一出口闸（本块唯一裁决点；故障时实值出口改写字面量安全值，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：停给棉字面量 / Safe stop literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 给棉线速指令 [m/min] / Feed speed command *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fErr := _fErr;                                                                   (* 偏差诊断出口 [mm] / Error outlet *)
fIntAcc := _fIntAcc;                                                             (* 积分累计诊断出口 [mm*s] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④，置于解除段之后） *)
IF _bFault AND (_eState <> E_DL_SliverFeedState.eFault) THEN
    _eState := E_DL_SliverFeedState.eFault;                                      (* 补迁故障相 / Force fault phase *)
END_IF

(* 段 8：出口映射（bError 与 eState 同源，R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
