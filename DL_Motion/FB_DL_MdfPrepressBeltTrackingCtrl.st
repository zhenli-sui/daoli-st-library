(*
  FB_DL_MdfPrepressBeltTrackingCtrl — 预压机钢带纠偏单环，含边部检测死区与积分分离
  分类：DL_Motion | 复杂度：C2 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：钢带边部偏差 2.5 mm，死区 ±1.0 mm，Kp=4.0 %/mm，Ki=0.10 %/(mm*s)
                → 超出死区量 = 2.5 - 1.0 = 1.5 mm
                → 比例项 = 4.0*1.5 = 6.0 % → 积分项（稳态 10 mm*s）= 1.0 % → 输出 7.0 %
                → 纠偏缸动作方向与偏差同号（偏正即向负方向纠，由执行机构接线保证）
  死区说明：|偏差| <= fDeadband 时输出强制 0 %（不作微动，防纠偏缸爬行），积分同时冻结；
            超死区后按「偏差减去死区」的净量参与 PI，避免死区边界阶跃
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（纠偏缸中位，安全侧）
*)
TYPE E_DL_PrepressTrackState :
(
    eIdle  := 0,                             (* 未使能：输出归零、积分清零 / Disabled *)
    eRun   := 10,                            (* 纠偏闭环运行 / Tracking loop running *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_PrepressTrackCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益/死区越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_MdfPrepressBeltTrackingCtrl
VAR_INPUT
    fEdgeDev    : REAL := 0.0;               (* 钢带边部偏差实测（正=偏操作侧）[mm] / Belt edge deviation *)
    fDeadband   : REAL := 1.0;               (* 纠偏死区半宽，域 > 0 [mm] / Deadband half width *)
    fBandMax    : REAL := 20.0;              (* 纠偏行程可表上限 [mm] / Correction travel ceiling *)
    fKp         : REAL := 4.0;               (* 比例增益 [% per mm] / Proportional gain *)
    fKi         : REAL := 0.10;              (* 积分增益 [%/(mm*s)] / Integral gain *)
    fOutMin     : REAL := -100.0;            (* 纠偏输出下限（负=反向）[%] / Output lower limit *)
    fOutMax     : REAL := 100.0;             (* 纠偏输出上限 [%] / Output upper limit *)
    fDtSec      : REAL := 0.02;              (* 任务采样周期 [s] / Task sampling period *)
    bEnable     : BOOL := TRUE;              (* 闭环使能 [-] / Loop enable *)
    bReset      : BOOL := FALSE;             (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut        : REAL;                      (* 纠偏缸输出指令 [%] / Correction cylinder command *)
    fErr        : REAL;                      (* 净偏差（已扣死区）[mm] / Net deviation after deadband *)
    fIntAcc     : REAL;                      (* 积分累计量 [mm*s] / Integral accumulator *)
    bInDeadband : BOOL;                      (* 当前处于死区内（无动作）[-] / Within deadband *)
    bSat        : BOOL;                      (* 输出已达限幅边界 [-] / Output at limit *)
    bValid      : BOOL;                      (* 输出有效 [-] / Output valid *)
    eState      : E_DL_PrepressTrackState;   (* 状态出口 [-] / State outlet *)
    eCause      : E_DL_PrepressTrackCause;   (* 故障成因出口 [-] / Fault cause outlet *)
    bError      : BOOL;                      (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState  : E_DL_PrepressTrackState := E_DL_PrepressTrackState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause  : E_DL_PrepressTrackCause := E_DL_PrepressTrackCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault  : BOOL;                         (* 故障锁存位 / Latched fault *)
    _bCfgBad : BOOL;                         (* 组态非法当拍量 / Illegal config this scan *)
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness *)
    rtReset  : R_TRIG;                       (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc : REAL;                         (* 积分内部量 [mm*s] / Integral internal *)
    _fErr    : REAL;                         (* 净偏差内部量 [mm] / Net error internal *)
    _fP      : REAL;                         (* 比例项 [%] / Proportional term *)
    _fI      : REAL;                         (* 积分项 [%] / Integral term *)
    _fRaw    : REAL;                         (* 未限幅输出 [%] / Unclamped output *)
    _fOut    : REAL;                         (* 限幅后候选 [%] / Clamped candidate *)
END_VAR
VAR CONSTANT
    MPT_EPS : REAL := 1.0E-6;                (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fEdgeDev <> fEdgeDev) OR ((fEdgeDev - fEdgeDev) <> (fEdgeDev - fEdgeDev)) THEN
    _bFin := FALSE;                                                              (* 偏差非有限 / Non-finite deviation *)
END_IF
IF (fDeadband <> fDeadband) OR ((fDeadband - fDeadband) <> (fDeadband - fDeadband)) THEN
    _bFin := FALSE;                                                              (* 死区非有限 / Non-finite deadband *)
END_IF
IF (fBandMax <> fBandMax) OR ((fBandMax - fBandMax) <> (fBandMax - fBandMax)) THEN
    _bFin := FALSE;                                                              (* 行程上限非有限 / Non-finite travel ceiling *)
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
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fOutMax - fOutMin) <= MPT_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= MPT_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fDeadband <= MPT_EPS) OR (fDeadband > fBandMax)                  (* 死区区间（须小于行程） / Deadband range *)
            OR (fBandMax <= MPT_EPS)                                             (* 行程上限须为正 / Positive travel ceiling *)
            OR (fKp < 0.0) OR (fKi < 0.0);                                       (* 增益负域闸 / Negative gain *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)
bInDeadband := FALSE;                                                            (* 死区指示预清 / Preset deadband flag *)

(* 段 2：复位沿处理（作用域：清积分 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [mm*s] / Clear integral *)
    _fErr := 0.0;                                                                (* 清净偏差 [mm] / Clear net error *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_PrepressTrackCause.eNone;                                    (* 清成因 / Clear cause *)
    _eState := E_DL_PrepressTrackState.eIdle;                                    (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_PrepressTrackCause.eCfgIllegal;                          (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_PrepressTrackCause.eNonFinite;                           (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_PrepressTrackState.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_PrepressTrackState.eIdle:                                               (* 未使能：输出归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [mm*s] / Clear integral *)
        _fErr := 0.0;                                                            (* 净偏差归零 [mm] / Zero net error *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_PrepressTrackState.eRun;                             (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_PrepressTrackState.eRun:                                                (* 死区分离 + PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_PrepressTrackState.eIdle;                            (* 撤使能回空闲 / Back to idle *)
        ELSIF ABS(fEdgeDev) <= fDeadband THEN
            bInDeadband := TRUE;                                                 (* 死区内：不动作 / Within deadband *)
            _fErr := 0.0;                                                        (* 净偏差置 0（死区吞掉） / Net error zero *)
            _fIntAcc := 0.0;                                                     (* 死区内积分冻结并清零（防爬行） / Freeze integral *)
            _fOut := 0.0;                                                        (* 输出强制中位 [%] / Force neutral *)
        ELSE
            IF fEdgeDev > 0.0 THEN
                _fErr := fEdgeDev - fDeadband;                                   (* 正向净偏差 [mm] / Positive net error *)
            ELSE
                _fErr := fEdgeDev + fDeadband;                                   (* 反向净偏差 [mm] / Negative net error *)
            END_IF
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
    E_DL_PrepressTrackState.eFault:                                              (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_PrepressTrackState.eFault;                               (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_PrepressTrackCause.ePhaseBad;                            (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 净偏差非有限 / Non-finite net error *)
    _eCause := E_DL_PrepressTrackCause.eNonFinite;                               (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分非有限 / Non-finite integral *)
    _eCause := E_DL_PrepressTrackCause.eNonFinite;                               (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_PrepressTrackCause.eOutBad;                                  (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_PrepressTrackCause.eOutBad;                                  (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：纠偏缸中位字面量 / Safe neutral literal *)
    fErr := 0.0;                                                                 (* 安全侧：偏差出口写字面量 / Safe literal *)
    bInDeadband := FALSE;                                                        (* 安全侧：死区位撤销 / Deadband cleared *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 纠偏输出指令 [%] / Correction command *)
    fErr := _fErr;                                                               (* 净偏差 [mm] / Net error *)
    bInDeadband := (ABS(_fErr) <= MPT_EPS);                                      (* 死区位由净偏差派生 / Deadband from net error *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [mm*s] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_PrepressTrackState.eFault) THEN
    _eState := E_DL_PrepressTrackState.eFault;                                   (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
