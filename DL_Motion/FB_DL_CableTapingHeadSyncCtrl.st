(*
  FB_DL_CableTapingHeadSyncCtrl — 绕包带头与线速电子同步，搭盖率闭环修正节距
  分类：DL_Motion | 复杂度：C2 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：线速 30.0 m/min，带材宽 25.0 mm，搭盖率设定 30.0 %，实测搭盖 28.0 %
                → 节距 = 25.0*(1-0.30) = 17.50 mm
                → 带头转速 = 30.0*1000/17.50 = 1714.3 r/min
                → 搭盖偏差 +2.0 %，Kp=8.0 (r/min)/%，积分 0 → 转速修正 +16.0 → 1730.3 r/min
  量纲说明：线速 m/min 乘 1000 转 mm/min，除节距 mm 得 r/min；搭盖率与节距反比关系
  输出语义声明（R191）：bEnable=FALSE 或故障时 fHeadRpm := 0.0 r/min（带头停转，安全侧）
*)
TYPE E_DL_TapingSyncState :
(
    eIdle  := 0,                             (* 未使能：带头停转 / Disabled *)
    eRun   := 10,                            (* 电子同步运行 / Electronic synchronisation *)
    eFault := 90                             (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_TapingSyncCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：带宽/搭盖/线速/量程/周期越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOutBad    := 3,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_CableTapingHeadSyncCtrl
VAR_INPUT
    fLineSpeed   : REAL := 30.0;             (* 线速（牵引速度）[m/min] / Line speed *)
    fTapeWidth   : REAL := 25.0;             (* 带材宽度 [mm] / Tape width *)
    fOverlapSp   : REAL := 30.0;             (* 搭盖率设定 [%] / Overlap setpoint *)
    fOverlapMeas : REAL := 28.0;             (* 搭盖率实测 [%] / Measured overlap *)
    fKp          : REAL := 8.0;              (* 搭盖修正比例增益 [(r/min)/%] / Overlap trim gain *)
    fKi          : REAL := 0.1;              (* 搭盖修正积分增益 [(r/min)/(%*s)] / Integral trim gain *)
    fRpmMin      : REAL := 0.0;              (* 带头转速下限 [r/min] / Head speed lower limit *)
    fRpmMax      : REAL := 4000.0;           (* 带头转速上限 [r/min] / Head speed upper limit *)
    fDtSec       : REAL := 0.01;             (* 任务采样周期 [s] / Task sampling period *)
    bEnable      : BOOL := TRUE;             (* 同步使能 [-] / Sync enable *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fHeadRpmCmd  : REAL;                     (* 带头转速指令 [r/min] / Head speed command *)
    fPitchMm     : REAL;                     (* 折算绕包节距 [mm] / Effective taping pitch *)
    fOverlapErr  : REAL;                     (* 搭盖率偏差 [%] / Overlap error *)
    fIntAcc      : REAL;                     (* 搭盖修正积分量 [%*s] / Integral accumulator *)
    bSat         : BOOL;                     (* 输出已达限幅边界 [-] / Output at limit *)
    bValid       : BOOL;                     (* 输出有效 [-] / Output valid *)
    eState       : E_DL_TapingSyncState;     (* 状态出口 [-] / State outlet *)
    eCause       : E_DL_TapingSyncCause;     (* 故障成因出口 [-] / Fault cause outlet *)
    bError       : BOOL;                     (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState   : E_DL_TapingSyncState := E_DL_TapingSyncState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause   : E_DL_TapingSyncCause := E_DL_TapingSyncCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault   : BOOL;                        (* 故障锁存位 / Latched fault *)
    _bCfgBad  : BOOL;                        (* 组态非法当拍量 / Illegal config this scan *)
    _bFin     : BOOL;                        (* 入参有限性当拍量 / Input finiteness *)
    rtReset   : R_TRIG;                      (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc  : REAL;                        (* 积分内部量 [%*s] / Integral internal *)
    _fPitch   : REAL;                        (* 节距中间量 [mm] / Pitch intermediate *)
    _fBase    : REAL;                        (* 基准转速中间量 [r/min] / Base speed intermediate *)
    _fErr     : REAL;                        (* 搭盖偏差内部量 [%] / Overlap error internal *)
    _fTrim    : REAL;                        (* 修正量中间量 [r/min] / Trim intermediate *)
    _fRaw     : REAL;                        (* 未限幅输出 [r/min] / Unclamped output *)
    _fOut     : REAL;                        (* 限幅后候选 [r/min] / Clamped candidate *)
END_VAR
VAR CONSTANT
    CTH_MM_PER_M : REAL := 1000.0;           (* 米转毫米基数 [mm/m] / Millimetre per metre *)
    CTH_PCT      : REAL := 100.0;            (* 百分比基数 [%] / Percent base *)
    CTH_PITCH_MIN : REAL := 0.1;             (* 节距下限（防除零）[mm] / Pitch lower bound *)
    CTH_EPS      : REAL := 1.0E-6;           (* 实数容差 [-] / Epsilon *)
    CTH_RPM_MAX  : REAL := 20000.0;          (* 转速可表上限 [r/min] / Speed ceiling *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fLineSpeed <> fLineSpeed) OR ((fLineSpeed - fLineSpeed) <> (fLineSpeed - fLineSpeed)) THEN
    _bFin := FALSE;                                                              (* 线速非有限 / Non-finite line speed *)
END_IF
IF (fTapeWidth <> fTapeWidth) OR ((fTapeWidth - fTapeWidth) <> (fTapeWidth - fTapeWidth)) THEN
    _bFin := FALSE;                                                              (* 带宽非有限 / Non-finite tape width *)
END_IF
IF (fOverlapSp <> fOverlapSp) OR ((fOverlapSp - fOverlapSp) <> (fOverlapSp - fOverlapSp)) THEN
    _bFin := FALSE;                                                              (* 搭盖设定非有限 / Non-finite overlap setpoint *)
END_IF
IF (fOverlapMeas <> fOverlapMeas) OR ((fOverlapMeas - fOverlapMeas) <> (fOverlapMeas - fOverlapMeas)) THEN
    _bFin := FALSE;                                                              (* 搭盖实测非有限 / Non-finite overlap measurement *)
END_IF
IF (fKp <> fKp) OR ((fKp - fKp) <> (fKp - fKp)) THEN
    _bFin := FALSE;                                                              (* 比例增益非有限 / Non-finite Kp *)
END_IF
IF (fKi <> fKi) OR ((fKi - fKi) <> (fKi - fKi)) THEN
    _bFin := FALSE;                                                              (* 积分增益非有限 / Non-finite Ki *)
END_IF
IF (fRpmMin <> fRpmMin) OR ((fRpmMin - fRpmMin) <> (fRpmMin - fRpmMin)) THEN
    _bFin := FALSE;                                                              (* 转速下限非有限 / Non-finite lower limit *)
END_IF
IF (fRpmMax <> fRpmMax) OR ((fRpmMax - fRpmMax) <> (fRpmMax - fRpmMax)) THEN
    _bFin := FALSE;                                                              (* 转速上限非有限 / Non-finite upper limit *)
END_IF
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fRpmMax - fRpmMin) <= CTH_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= CTH_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fTapeWidth <= CTH_EPS)                                           (* 带宽须为正 / Positive tape width *)
            OR (fLineSpeed < 0.0) OR (fLineSpeed > CTH_RPM_MAX)                  (* 线速区间 / Line speed range *)
            OR (fOverlapSp < 0.0) OR (fOverlapSp >= 95.0)                        (* 搭盖设定区间（<95 % 防节距塌缩） / Overlap range *)
            OR (fOverlapMeas < 0.0) OR (fOverlapMeas > CTH_PCT)                  (* 搭盖实测区间 / Overlap range *)
            OR (fKp < 0.0) OR (fKi < 0.0)                                        (* 增益负域闸 / Negative gain *)
            OR (fRpmMax > CTH_RPM_MAX);                                          (* 转速上限可表性 / Speed ceiling *)

(* 段 1：单拍量预清零（R107） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [%*s] / Clear integral *)
    _fErr := 0.0;                                                                (* 清偏差 [%] / Clear error *)
    _fPitch := 0.0;                                                              (* 清节距 [mm] / Clear pitch *)
    _fBase := 0.0;                                                               (* 清基准转速 [r/min] / Clear base speed *)
    _fOut := 0.0;                                                                (* 清输出候选 [r/min] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_TapingSyncCause.eNone;                                       (* 清成因 / Clear cause *)
    _eState := E_DL_TapingSyncState.eIdle;                                       (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_TapingSyncCause.eCfgIllegal;                             (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_TapingSyncCause.eNonFinite;                              (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_TapingSyncState.eFault;                                      (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_TapingSyncState.eIdle:                                                  (* 未使能：带头停转、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [%*s] / Clear integral *)
        _fErr := 0.0;                                                            (* 偏差归零 [%] / Zero error *)
        _fPitch := 0.0;                                                          (* 节距归零 [mm] / Zero pitch *)
        _fBase := 0.0;                                                           (* 基准转速归零 [r/min] / Zero base speed *)
        _fOut := 0.0;                                                            (* 输出候选归零 [r/min] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_TapingSyncState.eRun;                                (* 进入同步（带闸位复检） / Enter run *)
        END_IF
    E_DL_TapingSyncState.eRun:                                                   (* 节距换算基准 + 搭盖 PI 修正 + 抗饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_TapingSyncState.eIdle;                               (* 撤使能回空闲 / Back to idle *)
        ELSE
            _fPitch := fTapeWidth * (1.0 - fOverlapSp / CTH_PCT);                (* 节距 = 宽度*(1-搭盖) [mm] / Pitch *)
            IF _fPitch < CTH_PITCH_MIN THEN
                _fPitch := CTH_PITCH_MIN;                                        (* 节距下限钳位（防除零） / Pitch floor *)
            END_IF
            _fBase := fLineSpeed * CTH_MM_PER_M / _fPitch;                       (* 基准带头转速 [r/min] / Base speed *)
            _fErr := fOverlapSp - fOverlapMeas;                                  (* 搭盖偏差 [%] / Overlap error *)
            _fTrim := fKp * _fErr + fKi * _fIntAcc;                              (* 修正量 [r/min] / Trim *)
            _fRaw := _fBase + _fTrim;                                            (* 未限幅输出 [r/min] / Raw output *)
            IF (_fRaw > fRpmMin) AND (_fRaw < fRpmMax) THEN
                _fIntAcc := _fIntAcc + _fErr * fDtSec;                           (* 未饱和才积分（抗饱和） / Conditional integration *)
            END_IF
            _fTrim := fKp * _fErr + fKi * _fIntAcc;                              (* 用更新积分重算修正 [r/min] / Recompute trim *)
            _fRaw := _fBase + _fTrim;                                            (* 重算未限幅输出 [r/min] / Recompute raw *)
            IF _fRaw < fRpmMin THEN
                _fOut := fRpmMin;                                                (* 下限饱和 [r/min] / Lower saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSIF _fRaw > fRpmMax THEN
                _fOut := fRpmMax;                                                (* 上限饱和 [r/min] / Upper saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSE
                _fOut := _fRaw;                                                  (* 区间内直通 [r/min] / Pass through *)
            END_IF
        END_IF
    E_DL_TapingSyncState.eFault:                                                 (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_TapingSyncState.eFault;                                  (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_TapingSyncCause.ePhaseBad;                               (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fPitch <> _fPitch) OR ((_fPitch - _fPitch) <> (_fPitch - _fPitch)) THEN
    _bFault := TRUE;                                                             (* 节距非有限 / Non-finite pitch *)
    _eCause := E_DL_TapingSyncCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fBase <> _fBase) OR ((_fBase - _fBase) <> (_fBase - _fBase)) THEN
    _bFault := TRUE;                                                             (* 基准转速非有限 / Non-finite base speed *)
    _eCause := E_DL_TapingSyncCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_TapingSyncCause.eNonFinite;                                  (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_TapingSyncCause.eOutBad;                                     (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fRpmMin) OR (_fOut > fRpmMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_TapingSyncCause.eOutBad;                                     (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fHeadRpmCmd := 0.0;                                                          (* 安全侧：带头停转字面量 / Safe stop literal *)
    fPitchMm := 0.0;                                                             (* 安全侧：节距出口写字面量 / Safe literal *)
    fOverlapErr := 0.0;                                                          (* 安全侧：偏差出口写字面量 / Safe literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fHeadRpmCmd := _fOut;                                                        (* 带头转速指令 [r/min] / Head speed command *)
    fPitchMm := _fPitch;                                                         (* 折算节距 [mm] / Pitch outlet *)
    fOverlapErr := _fErr;                                                        (* 搭盖偏差 [%] / Overlap error *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [%*s] / Integral outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_TapingSyncState.eFault) THEN
    _eState := E_DL_TapingSyncState.eFault;                                      (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
