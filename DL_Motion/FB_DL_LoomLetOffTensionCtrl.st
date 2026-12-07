(*
  FB_DL_LoomLetOffTensionCtrl — 织机送经张力单环 PI，叠加经轴退绕直径前馈补偿
  分类：DL_Motion | 复杂度：C2 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：经轴直径 800 mm，满轴 1000 mm，前馈增益 50.0 %，张力设定 30.0 cN
                → 直径比 = 800/1000 = 0.800（直径递减，力矩需求递减）
                → 前馈量 = 50.0 * 0.800 = 40.0 %
                → 实测 30.6 cN，偏差 -0.6 cN，Kp=0.4 → 比例 -0.24 %
                → 输出 = 40.0 - 0.24 = 39.76 %
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（送经电机松闸停送经，经纱靠张力辊保持）
*)
TYPE E_DL_LoomLetOffState :
(
    eIdle  := 0,                             (* 未使能：输出归零、积分清零 / Disabled *)
    eRun   := 10,                            (* 送经闭环运行 / Let-off loop running *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_LoomLetOffCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益/直径越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_LoomLetOffTensionCtrl
VAR_INPUT
    fTensionMeas : REAL := 0.0;              (* 经纱张力实测 [cN] / Measured warp tension *)
    fTensionSp   : REAL := 30.0;             (* 经纱张力设定 [cN] / Warp tension setpoint *)
    fBeamDia     : REAL := 800.0;            (* 经轴当前卷径 [mm] / Current warp beam diameter *)
    fBeamDiaMax  : REAL := 1000.0;           (* 满轴卷径 [mm] / Full beam diameter *)
    fKff         : REAL := 50.0;             (* 直径前馈增益 [%] / Diameter feedforward gain *)
    fKp          : REAL := 0.4;              (* 比例增益 [% per cN] / Proportional gain *)
    fKi          : REAL := 0.01;             (* 积分增益 [%/(cN*s)] / Integral gain *)
    fOutMin      : REAL := 0.0;              (* 送经输出下限 [%] / Output lower limit *)
    fOutMax      : REAL := 100.0;            (* 送经输出上限 [%] / Output upper limit *)
    fDtSec       : REAL := 0.01;             (* 任务采样周期 [s] / Task sampling period *)
    bEnable      : BOOL := TRUE;             (* 闭环使能 [-] / Loop enable *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut    : REAL;                          (* 送经驱动输出指令 [%] / Let-off drive command *)
    fFf     : REAL;                          (* 直径前馈分量 [%] / Diameter feedforward component *)
    fErr    : REAL;                          (* 张力偏差（设定减实测）[cN] / Tension error *)
    fIntAcc : REAL;                          (* 积分累计量 [cN*s] / Integral accumulator *)
    bSat    : BOOL;                          (* 输出已达限幅边界 [-] / Output at limit *)
    bValid  : BOOL;                          (* 输出有效 [-] / Output valid *)
    eState  : E_DL_LoomLetOffState;          (* 状态出口 [-] / State outlet *)
    eCause  : E_DL_LoomLetOffCause;          (* 故障成因出口 [-] / Fault cause outlet *)
    bError  : BOOL;                          (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState  : E_DL_LoomLetOffState := E_DL_LoomLetOffState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause  : E_DL_LoomLetOffCause := E_DL_LoomLetOffCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault  : BOOL;                         (* 故障锁存位 / Latched fault *)
    _bCfgBad : BOOL;                         (* 组态非法当拍量 / Illegal config this scan *)
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness *)
    rtReset  : R_TRIG;                       (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc : REAL;                         (* 积分累计内部量 [cN*s] / Integral internal *)
    _fRatio  : REAL;                         (* 直径比 [-] / Diameter ratio *)
    _fFf     : REAL;                         (* 前馈分量中间量 [%] / Feedforward intermediate *)
    _fErr    : REAL;                         (* 偏差内部量 [cN] / Error internal *)
    _fP      : REAL;                         (* 比例项 [%] / Proportional term *)
    _fI      : REAL;                         (* 积分项 [%] / Integral term *)
    _fRaw    : REAL;                         (* 未限幅输出 [%] / Unclamped output *)
    _fOut    : REAL;                         (* 限幅后候选 [%] / Clamped candidate *)
END_VAR
VAR CONSTANT
    LLT_EPS      : REAL := 1.0E-6;           (* 实数容差 [-] / Epsilon *)
    LLT_PCT_BASE : REAL := 100.0;            (* 百分比基数 [%] / Percent base *)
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
IF (fBeamDia <> fBeamDia) OR ((fBeamDia - fBeamDia) <> (fBeamDia - fBeamDia)) THEN
    _bFin := FALSE;                                                              (* 当前卷径非有限 / Non-finite beam diameter *)
END_IF
IF (fBeamDiaMax <> fBeamDiaMax) OR ((fBeamDiaMax - fBeamDiaMax) <> (fBeamDiaMax - fBeamDiaMax)) THEN
    _bFin := FALSE;                                                              (* 满轴卷径非有限 / Non-finite max diameter *)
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
_bCfgBad := ((fOutMax - fOutMin) <= LLT_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= LLT_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fTensionSp <= LLT_EPS)                                           (* 张力设定须为正 / Positive setpoint *)
            OR (fBeamDiaMax <= LLT_EPS)                                          (* 满轴卷径须为正（分母） / Positive max diameter *)
            OR (fBeamDia <= LLT_EPS) OR (fBeamDia > fBeamDiaMax)                 (* 当前卷径区间闸 / Diameter range *)
            OR (fKff < 0.0) OR (fKp < 0.0) OR (fKi < 0.0);                       (* 增益负域闸 / Negative gain *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清前馈 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [cN*s] / Clear integral *)
    _fFf := 0.0;                                                                 (* 清前馈分量 [%] / Clear feedforward *)
    _fErr := 0.0;                                                                (* 清偏差 [cN] / Clear error *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_LoomLetOffCause.eNone;                                       (* 清成因 / Clear cause *)
    _eState := E_DL_LoomLetOffState.eIdle;                                       (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_LoomLetOffCause.eCfgIllegal;                             (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_LoomLetOffCause.eNonFinite;                              (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_LoomLetOffState.eFault;                                      (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_LoomLetOffState.eIdle:                                                  (* 未使能：输出归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [cN*s] / Clear integral *)
        _fErr := 0.0;                                                            (* 偏差归零 [cN] / Zero error *)
        _fFf := 0.0;                                                             (* 前馈归零 [%] / Zero feedforward *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_LoomLetOffState.eRun;                                (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_LoomLetOffState.eRun:                                                   (* 直径前馈 + PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_LoomLetOffState.eIdle;                               (* 撤使能回空闲 / Back to idle *)
        ELSE
            _fRatio := fBeamDia / fBeamDiaMax;                                   (* 直径比（域闸已证分母为正）[-] / Diameter ratio *)
            _fFf := fKff * _fRatio;                                              (* 前馈分量 [%] / Feedforward component *)
            _fErr := fTensionSp - fTensionMeas;                                  (* 张力偏差 [cN] / Tension error *)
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
    E_DL_LoomLetOffState.eFault:                                                 (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_LoomLetOffState.eFault;                                  (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_LoomLetOffCause.ePhaseBad;                               (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                                             (* 直径比非有限 / Non-finite ratio *)
    _eCause := E_DL_LoomLetOffCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fFf <> _fFf) OR ((_fFf - _fFf) <> (_fFf - _fFf)) THEN
    _bFault := TRUE;                                                             (* 前馈非有限 / Non-finite feedforward *)
    _eCause := E_DL_LoomLetOffCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_LoomLetOffCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分非有限 / Non-finite integral *)
    _eCause := E_DL_LoomLetOffCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_LoomLetOffCause.eOutBad;                                     (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_LoomLetOffCause.eOutBad;                                     (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：停送经字面量 / Safe stop literal *)
    fFf := 0.0;                                                                  (* 安全侧：前馈出口写字面量 / Safe literal *)
    fErr := 0.0;                                                                 (* 安全侧：偏差出口写字面量 / Safe literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 送经输出指令 [%] / Let-off command *)
    fFf := _fFf;                                                                 (* 前馈分量 [%] / Feedforward outlet *)
    fErr := _fErr;                                                               (* 张力偏差 [cN] / Tension error *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分累计诊断出口 [-] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_LoomLetOffState.eFault) THEN
    _eState := E_DL_LoomLetOffState.eFault;                                      (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
