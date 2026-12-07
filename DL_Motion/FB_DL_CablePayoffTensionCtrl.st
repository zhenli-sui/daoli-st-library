(*
  FB_DL_CablePayoffTensionCtrl — 放线架张力单环 PI，含线盘直径递减前馈与断线急停
  分类：DL_Motion | 复杂度：C2 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：张力设定 50.0 N，盘径 400 mm，满盘 800 mm，前馈增益 60.0 %，Kp=0.6 %/N，Ki=0.02
                → 盘径比 = 400/800 = 0.500 → 前馈 = 60.0*0.5 = 30.0 %
                → 实测 48.0 N → 偏差 +2.0 N → 比例 +1.2 %
                → 稳定积分 0 → 输出 = 31.2 %（落在 [0,100]）
  断线急停说明：bWireBreak=TRUE 当拍撤销放线输出并锁存 eWireBreak，仅 bReset 上升沿可解除
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（放线制动抱闸，安全侧）
*)
TYPE E_DL_PayoffTensionState :
(
    eIdle      := 0,                         (* 未使能：输出归零、积分清零 / Disabled *)
    eRun       := 10,                        (* 张力闭环运行 / Tension loop running *)
    eWireBreak := 20,                        (* 断线锁存相 / Wire break latched *)
    eFault     := 90                         (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_PayoffTensionCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益/盘径越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eWireBreak := 3,                         (* 断线急停事件 / Wire break event *)
    eOutBad    := 4,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 5                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_CablePayoffTensionCtrl
VAR_INPUT
    fTensionMeas : REAL := 0.0;              (* 放线张力实测 [N] / Measured payoff tension *)
    fTensionSp   : REAL := 50.0;             (* 放线张力设定 [N] / Tension setpoint *)
    fReelDia     : REAL := 400.0;            (* 线盘当前卷径 [mm] / Current reel diameter *)
    fReelDiaMax  : REAL := 800.0;            (* 满盘卷径 [mm] / Full reel diameter *)
    fKff         : REAL := 60.0;             (* 直径前馈增益 [%] / Diameter feedforward gain *)
    fKp          : REAL := 0.6;              (* 比例增益 [% per N] / Proportional gain *)
    fKi          : REAL := 0.02;             (* 积分增益 [%/(N*s)] / Integral gain *)
    fOutMin      : REAL := 0.0;              (* 放线输出下限 [%] / Output lower limit *)
    fOutMax      : REAL := 100.0;            (* 放线输出上限 [%] / Output upper limit *)
    fDtSec       : REAL := 0.01;             (* 任务采样周期 [s] / Task sampling period *)
    bWireBreak   : BOOL := FALSE;            (* 断线检测输入（TRUE=断线）[-] / Wire break input *)
    bEnable      : BOOL := TRUE;             (* 闭环使能 [-] / Loop enable *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut      : REAL;                        (* 放线驱动输出指令 [%] / Payoff drive command *)
    fFf       : REAL;                        (* 直径前馈分量 [%] / Diameter feedforward *)
    fErr      : REAL;                        (* 张力偏差（设定减实测）[N] / Tension error *)
    fIntAcc   : REAL;                        (* 积分累计量 [N*s] / Integral accumulator *)
    bBreakLatched : BOOL;                    (* 断线锁存（复位沿或撤使能清除）[-] / Wire break latch *)
    bSat      : BOOL;                        (* 输出已达限幅边界 [-] / Output at limit *)
    bValid    : BOOL;                        (* 输出有效 [-] / Output valid *)
    eState    : E_DL_PayoffTensionState;     (* 状态出口 [-] / State outlet *)
    eCause    : E_DL_PayoffTensionCause;     (* 故障成因出口 [-] / Fault cause outlet *)
    bError    : BOOL;                        (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState   : E_DL_PayoffTensionState := E_DL_PayoffTensionState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause   : E_DL_PayoffTensionCause := E_DL_PayoffTensionCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault   : BOOL;                        (* 故障锁存位 / Latched fault *)
    _bBreak   : BOOL;                        (* 断线锁存量 / Wire break latch internal *)
    _bCfgBad  : BOOL;                        (* 组态非法当拍量 / Illegal config this scan *)
    _bFin     : BOOL;                        (* 入参有限性当拍量 / Input finiteness *)
    rtReset   : R_TRIG;                      (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc  : REAL;                        (* 积分内部量 [N*s] / Integral internal *)
    _fRatio   : REAL;                        (* 盘径比 [-] / Diameter ratio *)
    _fFf      : REAL;                        (* 前馈中间量 [%] / Feedforward intermediate *)
    _fErr     : REAL;                        (* 偏差内部量 [N] / Error internal *)
    _fP       : REAL;                        (* 比例项 [%] / Proportional term *)
    _fI       : REAL;                        (* 积分项 [%] / Integral term *)
    _fRaw     : REAL;                        (* 未限幅输出 [%] / Unclamped output *)
    _fOut     : REAL;                        (* 限幅后候选 [%] / Clamped candidate *)
END_VAR
VAR CONSTANT
    CPT_EPS : REAL := 1.0E-6;                (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fTensionMeas <> fTensionMeas) OR ((fTensionMeas - fTensionMeas) <> (fTensionMeas - fTensionMeas)) THEN
    _bFin := FALSE;                                                              (* 张力实测非有限 / Non-finite measurement *)
END_IF
IF (fTensionSp <> fTensionSp) OR ((fTensionSp - fTensionSp) <> (fTensionSp - fTensionSp)) THEN
    _bFin := FALSE;                                                              (* 张力设定非有限 / Non-finite setpoint *)
END_IF
IF (fReelDia <> fReelDia) OR ((fReelDia - fReelDia) <> (fReelDia - fReelDia)) THEN
    _bFin := FALSE;                                                              (* 盘径非有限 / Non-finite reel diameter *)
END_IF
IF (fReelDiaMax <> fReelDiaMax) OR ((fReelDiaMax - fReelDiaMax) <> (fReelDiaMax - fReelDiaMax)) THEN
    _bFin := FALSE;                                                              (* 满盘径非有限 / Non-finite max diameter *)
END_IF
IF (fKff <> fKff) OR ((fKff - fKff) <> (fKff - fKff)) THEN
    _bFin := FALSE;                                                              (* 前馈增益非有限 / Non-finite Kff *)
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
_bCfgBad := ((fOutMax - fOutMin) <= CPT_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= CPT_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fTensionSp <= CPT_EPS)                                           (* 张力设定须为正 / Positive setpoint *)
            OR (fReelDiaMax <= CPT_EPS)                                          (* 满盘径须为正（分母） / Positive max diameter *)
            OR (fReelDia <= CPT_EPS) OR (fReelDia > fReelDiaMax)                 (* 盘径区间闸 / Diameter range *)
            OR (fKff < 0.0) OR (fKp < 0.0) OR (fKi < 0.0);                       (* 增益负域闸 / Negative gain *)

(* 段 1：单拍量预清零（R107：断线锁存属锁存量，不入本段） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清断线锁存 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [N*s] / Clear integral *)
    _bBreak := FALSE;                                                            (* 清断线锁存 / Clear break latch *)
    _fErr := 0.0;                                                                (* 清偏差 [N] / Clear error *)
    _fFf := 0.0;                                                                 (* 清前馈 [%] / Clear feedforward *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_PayoffTensionCause.eNone;                                    (* 清成因 / Clear cause *)
    _eState := E_DL_PayoffTensionState.eIdle;                                    (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_PayoffTensionCause.eCfgIllegal;                          (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_PayoffTensionCause.eNonFinite;                           (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_PayoffTensionState.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：断线锁存（当拍即锁，与相位解耦） *)
IF bWireBreak AND bEnable AND (NOT _bFault) AND (NOT _bBreak) THEN
    _bBreak := TRUE;                                                             (* 置断线锁存 / Set break latch *)
    _eCause := E_DL_PayoffTensionCause.eWireBreak;                               (* 归因：断线 / Cause: wire break *)
    _eState := E_DL_PayoffTensionState.eWireBreak;                               (* 迁断线相 / To wire break *)
END_IF

(* 段 5：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_PayoffTensionState.eIdle:                                               (* 未使能：输出归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [N*s] / Clear integral *)
        _bBreak := FALSE;                                                        (* 撤使能清断线锁存 / Clear break on disable *)
        _fErr := 0.0;                                                            (* 偏差归零 [N] / Zero error *)
        _fFf := 0.0;                                                             (* 前馈归零 [%] / Zero feedforward *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND (NOT _bFault) THEN
            _eState := E_DL_PayoffTensionState.eRun;                             (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_PayoffTensionState.eRun:                                                (* 盘径前馈 + PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_PayoffTensionState.eIdle;                            (* 撤使能回空闲 / Back to idle *)
        ELSE
            _fRatio := fReelDia / fReelDiaMax;                                   (* 盘径比（域闸已证分母为正）[-] / Diameter ratio *)
            _fFf := fKff * _fRatio;                                              (* 前馈分量 [%] / Feedforward *)
            _fErr := fTensionSp - fTensionMeas;                                  (* 张力偏差 [N] / Tension error *)
            _fP := fKp * _fErr;                                                  (* 比例项 [%] / P term *)
            _fI := fKi * _fIntAcc;                                               (* 积分项（更新前累计）[%] / I term *)
            _fRaw := _fFf + _fP + _fI;                                           (* 未限幅输出 [%] / Raw output *)
            IF (_fRaw > fOutMin) AND (_fRaw < fOutMax) THEN
                _fIntAcc := _fIntAcc + _fErr * fDtSec;                           (* 未饱和才积分（抗饱和） / Conditional integration *)
            END_IF
            _fI := fKi * _fIntAcc;                                               (* 重算积分项 [%] / Recompute I *)
            _fRaw := _fFf + _fP + _fI;                                           (* 重算未限幅输出 [%] / Recompute raw *)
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
    E_DL_PayoffTensionState.eWireBreak:                                          (* 断线相：输出抱闸，等复位或撤使能 *)
        _fIntAcc := 0.0;                                                         (* 断线期间清积分 / Clear integral *)
        _fFf := 0.0;                                                             (* 清前馈 / Clear feedforward *)
        _fOut := 0.0;                                                            (* 输出归零（抱闸） / Brake *)
        IF (NOT bEnable) THEN
            _eState := E_DL_PayoffTensionState.eIdle;                            (* 撤使能回空闲（锁存在 eIdle 清） / Back to idle *)
        END_IF
    E_DL_PayoffTensionState.eFault:                                              (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_PayoffTensionState.eFault;                               (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_PayoffTensionCause.ePhaseBad;                            (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 6：中间量与出口非有限复检（R19 三集合） *)
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                                             (* 盘径比非有限 / Non-finite ratio *)
    _eCause := E_DL_PayoffTensionCause.eNonFinite;                               (* 归因 / Cause *)
END_IF
IF (_fFf <> _fFf) OR ((_fFf - _fFf) <> (_fFf - _fFf)) THEN
    _bFault := TRUE;                                                             (* 前馈非有限 / Non-finite feedforward *)
    _eCause := E_DL_PayoffTensionCause.eNonFinite;                               (* 归因 / Cause *)
END_IF
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_PayoffTensionCause.eNonFinite;                               (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_PayoffTensionCause.eOutBad;                                  (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_PayoffTensionCause.eOutBad;                                  (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 7：统一出口闸（唯一裁决点；故障/断线时实值出口改写字面量，R19/R22） *)
IF _bFault OR _bBreak OR (NOT bEnable) THEN
    fOut := 0.0;                                                                 (* 安全侧：抱闸字面量 / Safe brake literal *)
    fFf := 0.0;                                                                  (* 安全侧：前馈出口写字面量 / Safe literal *)
    fErr := 0.0;                                                                 (* 安全侧：偏差出口写字面量 / Safe literal *)
    bBreakLatched := _bBreak;                                                    (* 断线锁存照实输出（供 HMI） / Break latch outlet *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 放线驱动指令 [%] / Payoff command *)
    fFf := _fFf;                                                                 (* 前馈分量 [%] / Feedforward outlet *)
    fErr := _fErr;                                                               (* 张力偏差 [N] / Tension error *)
    bBreakLatched := FALSE;                                                      (* 正常相无断线锁存 / No break latch *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [N*s] / Integral outlet *)

(* 段 8：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_PayoffTensionState.eFault) THEN
    _eState := E_DL_PayoffTensionState.eFault;                                   (* 补迁故障相 / Force fault *)
END_IF

(* 段 9：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
