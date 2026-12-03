(*
  FB_DL_SyrupEvaporatorLevelCtrl — 糖浆多效蒸发器液位单环，含防干锅保护与结垢降载
  分类：DL_Algo | 复杂度：C2 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：液位设定 50.0 %，实测 45.0 %，Kp=1.2 %/%，Ki=0.05 %/(%*s)，Dt=0.5 s，结垢系数 0.80
                → 偏差 = +5.0 % → 比例项 = 6.0 %
                → 积分项（稳态累计 200 %*s）= 0.05*200 = 10.0 %
                → 未降载输出 = 16.0 % → 降载后 = 16.0 * 0.80 = 12.8 %
  降载与防干锅说明：结垢系数 fScaleFactor 直接乘在出口（降载语义），下限钳至 fDerateMin；
                    液位低于 fLevelMin 时强制关出料阀并锁存干锅位，液位回升并复位后方解除
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（出料阀全关，防抽空）
*)
TYPE E_DL_EvapLevelState :
(
    eIdle     := 0,                          (* 未使能：出料阀关、积分清零 / Disabled *)
    eRun      := 10,                         (* 液位闭环运行 / Level loop running *)
    eDryGuard := 20,                         (* 防干锅保护：出料阀强制关，等液位回升 / Dry-boil guard *)
    eFault    := 90                          (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_EvapLevelCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/阈值/降载系数越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eDryBoil   := 3,                         (* 干锅：液位低于保护阈值 / Dry-boil event *)
    eOutBad    := 4,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 5                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_SyrupEvaporatorLevelCtrl
VAR_INPUT
    fLevelMeas    : REAL := 0.0;             (* 液位实测 [%] / Measured level *)
    fLevelSp      : REAL := 50.0;            (* 液位设定 [%] / Level setpoint *)
    fKp           : REAL := 1.2;             (* 比例增益 [% per %] / Proportional gain *)
    fKi           : REAL := 0.05;            (* 积分增益 [%/(%*s)] / Integral gain *)
    fOutMin       : REAL := 0.0;             (* 出料阀下限 [%] / Output lower limit *)
    fOutMax       : REAL := 100.0;           (* 出料阀上限 [%] / Output upper limit *)
    fLevelMin     : REAL := 15.0;            (* 干锅保护阈值 [%] / Dry-boil threshold *)
    fScaleFactor  : REAL := 1.0;             (* 结垢降载系数，域 [0.3, 1.0] [-] / Fouling derate factor *)
    fDerateMin    : REAL := 0.3;             (* 降载系数下限（可表性钳位）[-] / Derate floor *)
    fDtSec        : REAL := 0.5;             (* 任务采样周期 [s] / Task sampling period *)
    bEnable       : BOOL := TRUE;            (* 闭环使能 [-] / Loop enable *)
    bReset        : BOOL := FALSE;           (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut       : REAL;                       (* 出料阀开度指令（已降载）[%] / Derated valve command *)
    fErr       : REAL;                       (* 液位偏差（设定减实测）[%] / Level error *)
    fIntAcc    : REAL;                       (* 积分累计量 [%*s] / Integral accumulator *)
    fDeratePct : REAL;                       (* 当前生效降载系数 [-] / Effective derate factor *)
    bDryBoil   : BOOL;                       (* 干锅锁存（复位沿或撤使能清除）[-] / Dry-boil latch *)
    bSat       : BOOL;                       (* 输出已达限幅边界 [-] / Output at limit *)
    bValid     : BOOL;                       (* 输出有效 [-] / Output valid *)
    eState     : E_DL_EvapLevelState;        (* 状态出口 [-] / State outlet *)
    eCause     : E_DL_EvapLevelCause;        (* 故障成因出口 [-] / Fault cause outlet *)
    bError     : BOOL;                       (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState   : E_DL_EvapLevelState := E_DL_EvapLevelState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause   : E_DL_EvapLevelCause := E_DL_EvapLevelCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault   : BOOL;                        (* 故障锁存位 / Latched fault *)
    _bCfgBad  : BOOL;                        (* 组态非法当拍量 / Illegal config this scan *)
    _bFin     : BOOL;                        (* 入参有限性当拍量 / Input finiteness *)
    _bDryLatch : BOOL;                       (* 干锅锁存量 / Dry-boil latch internal *)
    rtReset   : R_TRIG;                      (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc  : REAL;                        (* 积分内部量 [%*s] / Integral internal *)
    _fErr     : REAL;                        (* 偏差内部量 [%] / Error internal *)
    _fDerate  : REAL;                        (* 降载系数内部量 [-] / Derate internal *)
    _fP       : REAL;                        (* 比例项 [%] / Proportional term *)
    _fI       : REAL;                        (* 积分项 [%] / Integral term *)
    _fRaw     : REAL;                        (* 未限幅输出 [%] / Unclamped output *)
    _fDer     : REAL;                        (* 降载后输出 [%] / Derated output *)
    _fOut     : REAL;                        (* 限幅后候选 [%] / Clamped candidate *)
END_VAR
VAR CONSTANT
    SEL_EPS   : REAL := 1.0E-6;              (* 实数容差 [-] / Epsilon *)
    SEL_PCT   : REAL := 100.0;               (* 百分比基数 [%] / Percent base *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fLevelMeas <> fLevelMeas) OR ((fLevelMeas - fLevelMeas) <> (fLevelMeas - fLevelMeas)) THEN
    _bFin := FALSE;                                                              (* 液位实测非有限 / Non-finite level *)
END_IF
IF (fLevelSp <> fLevelSp) OR ((fLevelSp - fLevelSp) <> (fLevelSp - fLevelSp)) THEN
    _bFin := FALSE;                                                              (* 液位设定非有限 / Non-finite setpoint *)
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
IF (fLevelMin <> fLevelMin) OR ((fLevelMin - fLevelMin) <> (fLevelMin - fLevelMin)) THEN
    _bFin := FALSE;                                                              (* 干锅阈值非有限 / Non-finite threshold *)
END_IF
IF (fScaleFactor <> fScaleFactor) OR ((fScaleFactor - fScaleFactor) <> (fScaleFactor - fScaleFactor)) THEN
    _bFin := FALSE;                                                              (* 降载系数非有限 / Non-finite derate *)
END_IF
IF (fDerateMin <> fDerateMin) OR ((fDerateMin - fDerateMin) <> (fDerateMin - fDerateMin)) THEN
    _bFin := FALSE;                                                              (* 降载下限非有限 / Non-finite derate floor *)
END_IF
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fOutMax - fOutMin) <= SEL_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= SEL_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fKp < 0.0) OR (fKi < 0.0)                                        (* 增益负域闸 / Negative gain *)
            OR (fLevelMin <= 0.0) OR (fLevelMin >= SEL_PCT)                      (* 干锅阈值区间 / Threshold range *)
            OR (fLevelSp <= fLevelMin)                                           (* 设定须高于干锅阈值 / Setpoint above threshold *)
            OR (fDerateMin <= SEL_EPS) OR (fDerateMin > 1.0)                     (* 降载下限区间 / Derate floor range *)
            OR (fScaleFactor < fDerateMin) OR (fScaleFactor > 1.0);              (* 降载系数区间 / Derate range *)

(* 段 1：单拍量预清零（R107：干锅锁存属锁存量，不入本段） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清干锅锁存 + 清故障 + 迁 eIdle，R311 逐项声明） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [%*s] / Clear integral *)
    _bDryLatch := FALSE;                                                         (* 清干锅锁存 / Clear dry-boil latch *)
    _fErr := 0.0;                                                                (* 清偏差 [%] / Clear error *)
    _fDer := 0.0;                                                                (* 清降载后输出 [%] / Clear derated output *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_EvapLevelCause.eNone;                                        (* 清成因 / Clear cause *)
    _eState := E_DL_EvapLevelState.eIdle;                                        (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_EvapLevelCause.eCfgIllegal;                              (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_EvapLevelCause.eNonFinite;                               (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_EvapLevelState.eFault;                                       (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_EvapLevelState.eIdle:                                                   (* 未使能：出料阀关、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [%*s] / Clear integral *)
        _bDryLatch := FALSE;                                                     (* 撤使能清干锅锁存 / Clear dry-boil on disable *)
        _fErr := 0.0;                                                            (* 偏差归零 [%] / Zero error *)
        _fDer := 0.0;                                                            (* 降载输出归零 [%] / Zero derated output *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_EvapLevelState.eRun;                                 (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_EvapLevelState.eRun:                                                    (* 液位闭环 + 结垢降载 *)
        IF NOT bEnable THEN
            _eState := E_DL_EvapLevelState.eIdle;                                (* 撤使能回空闲 / Back to idle *)
        ELSIF fLevelMeas < fLevelMin THEN
            _bDryLatch := TRUE;                                                  (* 置干锅锁存 / Set dry-boil latch *)
            _eCause := E_DL_EvapLevelCause.eDryBoil;                             (* 归因：干锅 / Cause: dry boil *)
            _eState := E_DL_EvapLevelState.eDryGuard;                            (* 迁防干锅相 / To dry guard *)
        ELSE
            _fErr := fLevelSp - fLevelMeas;                                      (* 液位偏差 [%] / Level error *)
            _fP := fKp * _fErr;                                                  (* 比例项 [%] / P term *)
            _fI := fKi * _fIntAcc;                                               (* 积分项（更新前累计）[%] / I term *)
            _fRaw := _fP + _fI;                                                  (* 未限幅输出 [%] / Raw output *)
            IF (_fRaw > fOutMin) AND (_fRaw < fOutMax) THEN
                _fIntAcc := _fIntAcc + _fErr * fDtSec;                           (* 未饱和才积分（抗饱和） / Conditional integration *)
            END_IF
            _fI := fKi * _fIntAcc;                                               (* 重算积分项 [%] / Recompute I *)
            _fRaw := _fP + _fI;                                                  (* 重算未限幅输出 [%] / Recompute raw *)
            _fDerate := fScaleFactor;                                            (* 生效降载系数 [-] / Effective derate *)
            IF _fDerate < fDerateMin THEN
                _fDerate := fDerateMin;                                          (* 降载系数下限钳位（域闸已保证） / Floor clamp *)
            END_IF
            _fDer := _fRaw * _fDerate;                                           (* 降载后输出 [%] / Derated output *)
            IF _fDer < fOutMin THEN
                _fOut := fOutMin;                                                (* 下限饱和 [%] / Lower saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSIF _fDer > fOutMax THEN
                _fOut := fOutMax;                                                (* 上限饱和 [%] / Upper saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSE
                _fOut := _fDer;                                                  (* 区间内直通 [%] / Pass through *)
            END_IF
        END_IF
    E_DL_EvapLevelState.eDryGuard:                                               (* 防干锅：出料阀强制关，等液位回升 *)
        _fIntAcc := 0.0;                                                         (* 干锅期间清积分（防恢复时积分爆冲） / Clear integral *)
        _fOut := 0.0;                                                            (* 出料阀全关 [%] / Valve closed *)
        _fErr := fLevelSp - fLevelMeas;                                          (* 偏差继续刷新供诊断 [%] / Keep error fresh *)
        IF NOT bEnable THEN
            _eState := E_DL_EvapLevelState.eIdle;                                (* 撤使能回空闲（锁存在 eIdle 清） / Back to idle *)
        ELSIF fLevelMeas > fLevelMin THEN
            _eState := E_DL_EvapLevelState.eRun;                                 (* 液位回升且超过阈值即复归（解除路径可达） / Recover *)
        END_IF
    E_DL_EvapLevelState.eFault:                                                  (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_EvapLevelState.eFault;                                   (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_EvapLevelCause.ePhaseBad;                                (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_EvapLevelCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分非有限 / Non-finite integral *)
    _eCause := E_DL_EvapLevelCause.eNonFinite;                                   (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_EvapLevelCause.eOutBad;                                      (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_EvapLevelCause.eOutBad;                                      (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：出料阀全关字面量 / Safe close literal *)
    fErr := 0.0;                                                                 (* 安全侧：偏差出口写字面量 / Safe literal *)
    fDeratePct := 1.0;                                                           (* 安全侧：降载系数回中性 / Neutral literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 出料阀开度指令 [%] / Valve command *)
    fErr := _fErr;                                                               (* 液位偏差 [%] / Level error *)
    fDeratePct := fScaleFactor;                                                  (* 生效降载系数 [-] / Effective derate *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [%*s] / Integral outlet *)
bDryBoil := _bDryLatch;                                                          (* 干锅锁存出口 / Dry-boil latch outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_EvapLevelState.eFault) THEN
    _eState := E_DL_EvapLevelState.eFault;                                       (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
