(*
  FB_DL_StarchJetCookerTempCtrl — 喷射液化器出口温度单环 PID，蒸汽阀限幅 + 无扰切换
  分类：DL_Algo | 复杂度：C2 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：出口温度设定 105.0 ℃，实测 104.0 ℃，Kp=3.0 %/℃，Ki=0.05 %/(℃*s)，Dt=0.1 s
                → 偏差 = +1.0 ℃ → 比例项 = 3.0 %
                → 无扰初始积分 = (跟踪阀位 45.0 - 3.0) / 0.05 = 840.0 ℃*s → 积分项 = 42.0 %
                → 首拍输出 = 3.0 + 42.0 = 45.0 %（等于跟踪阀位，无扰成立）
  无扰切换说明：使能沿当拍以 fOutTrack 反算积分初值，输出不跳变；fKi <= 0 时退化为纯比例并置组态故障
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（蒸汽阀全关，安全侧）
*)
TYPE E_DL_JetCookerState :
(
    eIdle  := 0,                             (* 未使能：输出归零、积分清零 / Disabled *)
    eRun   := 10,                            (* 温度闭环运行 / Temperature loop running *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_JetCookerCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_StarchJetCookerTempCtrl
VAR_INPUT
    fTempMeas : REAL := 0.0;                 (* 出口温度实测 [℃] / Outlet temperature *)
    fTempSp   : REAL := 105.0;               (* 出口温度设定 [℃] / Temperature setpoint *)
    fKp       : REAL := 3.0;                 (* 比例增益 [% per ℃] / Proportional gain *)
    fKi       : REAL := 0.05;                (* 积分增益 [%/(℃*s)] / Integral gain *)
    fOutMin   : REAL := 0.0;                 (* 蒸汽阀下限 [%] / Valve lower limit *)
    fOutMax   : REAL := 100.0;               (* 蒸汽阀上限 [%] / Valve upper limit *)
    fDtSec    : REAL := 0.1;                 (* 任务采样周期 [s] / Task sampling period *)
    fOutTrack : REAL := 0.0;                 (* 无扰跟踪阀位（投自动前的实际阀位）[%] / Bumpless tracking position *)
    bEnable   : BOOL := TRUE;                (* 闭环使能 [-] / Loop enable *)
    bReset    : BOOL := FALSE;               (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut    : REAL;                          (* 蒸汽阀开度指令 [%] / Steam valve command *)
    fErr    : REAL;                          (* 温度偏差（设定减实测）[℃] / Temperature error *)
    fIntAcc : REAL;                          (* 积分累计量 [℃*s] / Integral accumulator *)
    bSat    : BOOL;                          (* 输出已达限幅边界 [-] / Output at limit *)
    bValid  : BOOL;                          (* 输出有效 [-] / Output valid *)
    eState  : E_DL_JetCookerState;           (* 状态出口 [-] / State outlet *)
    eCause  : E_DL_JetCookerCause;           (* 故障成因出口 [-] / Fault cause outlet *)
    bError  : BOOL;                          (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState  : E_DL_JetCookerState := E_DL_JetCookerState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause  : E_DL_JetCookerCause := E_DL_JetCookerCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault  : BOOL;                         (* 故障锁存位 / Latched fault *)
    _bCfgBad : BOOL;                         (* 组态非法当拍量 / Illegal config this scan *)
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness *)
    _bInit   : BOOL;                         (* 无扰初始化标志 / Bumpless init flag *)
    rtReset  : R_TRIG;                       (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc : REAL;                         (* 积分累计内部量 [℃*s] / Integral internal *)
    _fErr    : REAL;                         (* 偏差内部量 [℃] / Error internal *)
    _fP      : REAL;                         (* 比例项 [%] / Proportional term *)
    _fI      : REAL;                         (* 积分项 [%] / Integral term *)
    _fRaw    : REAL;                         (* 未限幅输出 [%] / Unclamped output *)
    _fOut    : REAL;                         (* 限幅后候选 [%] / Clamped candidate *)
END_VAR
VAR CONSTANT
    JCT_EPS : REAL := 1.0E-6;                (* 实数容差（周期/增益/量程判据共用）[-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7 / FB50-1） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fTempMeas <> fTempMeas) OR ((fTempMeas - fTempMeas) <> (fTempMeas - fTempMeas)) THEN
    _bFin := FALSE;                                                              (* 实测温度非有限 / Non-finite measurement *)
END_IF
IF (fTempSp <> fTempSp) OR ((fTempSp - fTempSp) <> (fTempSp - fTempSp)) THEN
    _bFin := FALSE;                                                              (* 设定温度非有限 / Non-finite setpoint *)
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
IF (fOutTrack <> fOutTrack) OR ((fOutTrack - fOutTrack) <> (fOutTrack - fOutTrack)) THEN
    _bFin := FALSE;                                                              (* 跟踪阀位非有限 / Non-finite tracking position *)
END_IF
_bCfgBad := ((fOutMax - fOutMin) <= JCT_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= JCT_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fKp < 0.0) OR (fKi <= JCT_EPS)                                   (* 增益正域闸（Ki=0 破坏无扰反算） / Gain gate *)
            OR (fOutTrack < fOutMin) OR (fOutTrack > fOutMax);                   (* 跟踪阀位须在量程内 / Tracking within range *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清无扰标志 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [℃*s] / Clear integral *)
    _bInit := FALSE;                                                             (* 清无扰初始化标志 / Clear bumpless flag *)
    _fErr := 0.0;                                                                (* 清偏差 [℃] / Clear error *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_JetCookerCause.eNone;                                        (* 清成因 / Clear cause *)
    _eState := E_DL_JetCookerState.eIdle;                                        (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_JetCookerCause.eCfgIllegal;                              (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_JetCookerCause.eNonFinite;                               (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_JetCookerState.eFault;                                       (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_JetCookerState.eIdle:                                                   (* 未使能：输出归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [℃*s] / Clear integral *)
        _bInit := FALSE;                                                         (* 清无扰初始化标志 / Clear bumpless flag *)
        _fErr := 0.0;                                                            (* 偏差归零 [℃] / Zero error *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_JetCookerState.eRun;                                 (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_JetCookerState.eRun:                                                    (* 温度闭环：无扰投自动 + PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_JetCookerState.eIdle;                                (* 撤使能回空闲 / Back to idle *)
        ELSE
            _fErr := fTempSp - fTempMeas;                                        (* 温度偏差 [℃] / Temperature error *)
            _fP := fKp * _fErr;                                                  (* 比例项 [%] / P term *)
            IF NOT _bInit THEN
                _fIntAcc := (fOutTrack - _fP) / fKi;                             (* 无扰反算积分初值 [℃*s] / Bumpless integral seed *)
                _bInit := TRUE;                                                  (* 立无扰初始化标志 / Set bumpless flag *)
            END_IF
            _fI := fKi * _fIntAcc;                                               (* 积分项 [%] / I term *)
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
    E_DL_JetCookerState.eFault:                                                  (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_JetCookerState.eFault;                                   (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_JetCookerCause.ePhaseBad;                                (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_JetCookerCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分非有限 / Non-finite integral *)
    _eCause := E_DL_JetCookerCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_JetCookerCause.eOutBad;                                      (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_JetCookerCause.eOutBad;                                      (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：蒸汽阀全关字面量 / Safe close literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 蒸汽阀开度指令 [%] / Valve command *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fErr := _fErr;                                                                   (* 偏差诊断出口 [℃] / Error outlet *)
fIntAcc := _fIntAcc;                                                             (* 积分累计诊断出口 [℃*s] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_JetCookerState.eFault) THEN
    _eState := E_DL_JetCookerState.eFault;                                       (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
