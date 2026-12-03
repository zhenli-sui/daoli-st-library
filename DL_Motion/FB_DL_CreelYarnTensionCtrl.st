(*
  FB_DL_CreelYarnTensionCtrl — 整经筒子架纱线张力单环 PI，含随退绕行程递减的张力锥度给定
  分类：DL_Motion | 复杂度：C2 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：基础张力 20.0 cN，锥度 10 %，退绕行程比 0.50
                → 锥度折减系数 = 1 + 0.10*0.50 = 1.050
                → 有效设定 = 20.0 * 1.050 = 21.0 cN（外圈张力大、内层递增锥度）
                → 实测 20.0 cN → 偏差 +1.0 cN → 积分稳态 40 cN*s 时 Kp=0.5/Ki=0.02 输出 ≈ 1.3 %
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（张力器松闸，纱线不受控但不断纱）
*)
TYPE E_DL_CreelTensionState :
(
    eIdle  := 0,                             (* 未使能：输出归零、积分清零 / Disabled *)
    eRun   := 10,                            (* 张力闭环运行 / Tension loop running *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_CreelTensionCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益/锥度越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限或越量程 / Non-finite or out-of-range outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_CreelYarnTensionCtrl
VAR_INPUT
    fTensionMeas : REAL := 0.0;              (* 纱线张力实测 [cN] / Measured yarn tension *)
    fTensionBase : REAL := 20.0;             (* 基础张力设定 [cN] / Base tension setpoint *)
    fTaperPct    : REAL := 10.0;             (* 张力锥度百分比，域 [0, 50] [%] / Tension taper percentage *)
    fTravFrac    : REAL := 0.0;              (* 退绕行程比，域 [0, 1] [-] / Unwind travel fraction *)
    fKp          : REAL := 0.5;              (* 比例增益 [% per cN] / Proportional gain *)
    fKi          : REAL := 0.02;             (* 积分增益 [%/(cN*s)] / Integral gain *)
    fOutMin      : REAL := 0.0;              (* 张力器开度下限 [%] / Output lower limit *)
    fOutMax      : REAL := 100.0;            (* 张力器开度上限 [%] / Output upper limit *)
    fDtSec       : REAL := 0.01;             (* 任务采样周期 [s] / Task sampling period *)
    bEnable      : BOOL := TRUE;             (* 闭环使能 [-] / Loop enable *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut    : REAL;                          (* 张力器开度指令 [%] / Tensioner opening command *)
    fSpEff  : REAL;                          (* 锥度修正后有效张力设定 [cN] / Effective tension setpoint *)
    fErr    : REAL;                          (* 张力偏差（设定减实测）[cN] / Tension error *)
    fIntAcc : REAL;                          (* 积分累计量 [cN*s] / Integral accumulator *)
    bSat    : BOOL;                          (* 输出已达限幅边界 [-] / Output at limit *)
    bValid  : BOOL;                          (* 输出有效 [-] / Output valid *)
    eState  : E_DL_CreelTensionState;        (* 状态出口 [-] / State outlet *)
    eCause  : E_DL_CreelTensionCause;        (* 故障成因出口 [-] / Fault cause outlet *)
    bError  : BOOL;                          (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState  : E_DL_CreelTensionState := E_DL_CreelTensionState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause  : E_DL_CreelTensionCause := E_DL_CreelTensionCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault  : BOOL;                         (* 故障锁存位 / Latched fault *)
    _bCfgBad : BOOL;                         (* 组态非法当拍量 / Illegal config this scan *)
    _bFin    : BOOL;                         (* 入参有限性当拍量 / Input finiteness *)
    _bInit   : BOOL;                         (* 微分基准复用标志（仅首拍对齐） / Baseline init flag *)
    rtReset  : R_TRIG;                       (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc : REAL;                         (* 积分累计内部量 [cN*s] / Integral internal *)
    _fSpEff  : REAL;                         (* 有效设定中间量 [cN] / Effective setpoint *)
    _fErr    : REAL;                         (* 偏差内部量 [cN] / Error internal *)
    _fP      : REAL;                         (* 比例项 [%] / Proportional term *)
    _fI      : REAL;                         (* 积分项 [%] / Integral term *)
    _fRaw    : REAL;                         (* 未限幅输出 [%] / Unclamped output *)
    _fOut    : REAL;                         (* 限幅后候选 [%] / Clamped candidate *)
END_VAR
VAR CONSTANT
    CYT_EPS     : REAL := 1.0E-6;            (* 实数容差 [-] / Epsilon *)
    CYT_TAPER_MAX : REAL := 50.0;            (* 锥度百分比上限 [%] / Taper ceiling *)
    CYT_PCT_BASE : REAL := 100.0;            (* 百分比基数 [%] / Percent base *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fTensionMeas <> fTensionMeas) OR ((fTensionMeas - fTensionMeas) <> (fTensionMeas - fTensionMeas)) THEN
    _bFin := FALSE;                                                              (* 张力实测非有限 / Non-finite measurement *)
END_IF
IF (fTensionBase <> fTensionBase) OR ((fTensionBase - fTensionBase) <> (fTensionBase - fTensionBase)) THEN
    _bFin := FALSE;                                                              (* 基础张力非有限 / Non-finite base *)
END_IF
IF (fTaperPct <> fTaperPct) OR ((fTaperPct - fTaperPct) <> (fTaperPct - fTaperPct)) THEN
    _bFin := FALSE;                                                              (* 锥度非有限 / Non-finite taper *)
END_IF
IF (fTravFrac <> fTravFrac) OR ((fTravFrac - fTravFrac) <> (fTravFrac - fTravFrac)) THEN
    _bFin := FALSE;                                                              (* 行程比非有限 / Non-finite travel *)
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
_bCfgBad := ((fOutMax - fOutMin) <= CYT_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= CYT_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fTensionBase <= CYT_EPS)                                         (* 基础张力须为正 / Positive base *)
            OR (fKp < 0.0) OR (fKi < 0.0)                                        (* 增益负域闸 / Negative gain *)
            OR (fTaperPct < 0.0) OR (fTaperPct > CYT_TAPER_MAX)                  (* 锥度区间闸 / Taper range *)
            OR (fTravFrac < 0.0) OR (fTravFrac > 1.0);                           (* 行程比区间闸 / Travel range *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [cN*s] / Clear integral *)
    _bInit := FALSE;                                                             (* 清首拍对齐标志 / Clear baseline flag *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _fErr := 0.0;                                                                (* 清偏差 [cN] / Clear error *)
    _fSpEff := 0.0;                                                              (* 清有效设定 [cN] / Clear setpoint *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_CreelTensionCause.eNone;                                     (* 清成因 / Clear cause *)
    _eState := E_DL_CreelTensionState.eIdle;                                     (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_CreelTensionCause.eCfgIllegal;                           (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_CreelTensionCause.eNonFinite;                            (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_CreelTensionState.eFault;                                    (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_CreelTensionState.eIdle:                                                (* 未使能：输出归零、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [cN*s] / Clear integral *)
        _bInit := FALSE;                                                         (* 清首拍对齐标志 / Clear baseline flag *)
        _fErr := 0.0;                                                            (* 偏差归零 [cN] / Zero error *)
        _fSpEff := fTensionBase;                                                 (* 有效设定取基础值作显示 [cN] / Display setpoint *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_CreelTensionState.eRun;                              (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_CreelTensionState.eRun:                                                 (* 锥度给定 + PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_CreelTensionState.eIdle;                             (* 撤使能回空闲 / Back to idle *)
        ELSE
            _fSpEff := fTensionBase * (1.0 + (fTaperPct / CYT_PCT_BASE) * fTravFrac);   (* 锥度修正设定 [cN] / Tapered setpoint *)
            _fErr := _fSpEff - fTensionMeas;                                     (* 张力偏差 [cN] / Tension error *)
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
    E_DL_CreelTensionState.eFault:                                               (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_CreelTensionState.eFault;                                (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_CreelTensionCause.ePhaseBad;                             (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fSpEff <> _fSpEff) OR ((_fSpEff - _fSpEff) <> (_fSpEff - _fSpEff)) THEN
    _bFault := TRUE;                                                             (* 有效设定非有限 / Non-finite setpoint *)
    _eCause := E_DL_CreelTensionCause.eNonFinite;                                (* 归因 / Cause *)
END_IF
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_CreelTensionCause.eNonFinite;                                (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分非有限 / Non-finite integral *)
    _eCause := E_DL_CreelTensionCause.eNonFinite;                                (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_CreelTensionCause.eOutBad;                                   (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_CreelTensionCause.eOutBad;                                   (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：张力器松闸字面量 / Safe release literal *)
    fSpEff := fTensionBase;                                                      (* 设定出口回基础张力（已证有限） / Safe setpoint *)
    fErr := 0.0;                                                                 (* 偏差出口写字面量 / Safe error *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 张力器开度指令 [%] / Tensioner command *)
    fSpEff := _fSpEff;                                                           (* 有效张力设定 [cN] / Effective setpoint *)
    fErr := _fErr;                                                               (* 张力偏差 [cN] / Tension error *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分累计诊断出口 [cN*s] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_CreelTensionState.eFault) THEN
    _eState := E_DL_CreelTensionState.eFault;                                    (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
