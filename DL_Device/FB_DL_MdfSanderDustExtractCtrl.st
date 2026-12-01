(*
  FB_DL_MdfSanderDustExtractCtrl — 砂光机除尘器压差控制，脉冲清灰单状态机
  分类：DL_Device | 复杂度：C2 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：压差实测 1200 Pa，清灰起限 1500 Pa，回落目标 600 Pa，确认窗 5 s，
                脉冲宽 0.15 s，脉冲间隔 10 s，最大连喷 6 次
                → 1200 < 1500 不触发 → 保持 eFilter，脉冲阀全关
                → 若压差 1650 Pa 持续 5 s → 进 ePulse，喷 0.15 s / 停 10 s 循环
                → 连喷 6 次仍 > 1500 Pa → 判滤袋堵塞，锁存 bFilterClogged 并撤销风机许可
  输出语义声明（R191）：bEnable=FALSE 或堵塞锁存时 bPulseValve=FALSE 且 bFanPermit=FALSE
                         （脉冲阀全关、风机停，安全侧）
*)
TYPE E_DL_DustExtractState :
(
    eIdle    := 0,                           (* 未使能：脉冲阀关、风机许可撤销 / Disabled *)
    eFilter  := 10,                          (* 过滤运行：压差正常 / Filtering *)
    ePulse   := 20,                          (* 脉冲清灰：喷吹循环 / Pulse cleaning *)
    eFault   := 90                           (* 故障锁存相（滤袋堵塞/组态非法） / Fault latched *)
);
END_TYPE

TYPE E_DL_DustExtractCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：阈值/时间/次数越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 压差或中间量非有限 / Non-finite value *)
    eClogged   := 3,                         (* 滤袋堵塞（连喷无效） / Filter clogged *)
    ePhaseBad  := 4                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_MdfSanderDustExtractCtrl
VAR_INPUT
    fDiffPress   : REAL := 0.0;              (* 除尘器压差实测 [Pa] / Measured differential pressure *)
    fDiffHigh    : REAL := 1500.0;           (* 清灰启动压差阈值 [Pa] / Pulse start threshold *)
    fDiffLow     : REAL := 600.0;            (* 清灰完成压差目标 [Pa] / Pulse completion target *)
    tHighConfirm : TIME := T#5S;             (* 高压差确认窗，域 > 0 [s] / High pressure confirm window *)
    tPulseOn     : TIME := T#150MS;          (* 脉冲阀开启时间，域 > 0 [ms] / Pulse on time *)
    tPulseOff    : TIME := T#10S;            (* 脉冲间隔，域 > 0 [s] / Pulse off interval *)
    nMaxPulse    : INT := 6;                 (* 单轮最大连喷次数 1..20 [-] / Max pulses per round *)
    bEnable      : BOOL := TRUE;             (* 使能 [-] / Enable *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    bPulseValve  : BOOL;                     (* 脉冲阀指令 [-] / Pulse valve command *)
    bFanPermit   : BOOL;                     (* 除尘风机运行许可 [-] / Fan run permit *)
    bFilterClogged : BOOL;                   (* 滤袋堵塞锁存（复位沿或撤使能清除）[-] / Filter clogged latch *)
    fDiffOut     : REAL;                     (* 压差回读 [Pa] / Differential pressure readback *)
    udiPulseCnt  : UDINT;                    (* 本轮已喷次数 [-] / Pulses issued in this round *)
    eState       : E_DL_DustExtractState;    (* 状态出口 [-] / State outlet *)
    eCause       : E_DL_DustExtractCause;    (* 故障成因出口 [-] / Fault cause outlet *)
    bError       : BOOL;                     (* 故障锁存标志 [-] / Fault latch flag *)
    bValid       : BOOL;                     (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _eState    : E_DL_DustExtractState := E_DL_DustExtractState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause    : E_DL_DustExtractCause := E_DL_DustExtractCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault    : BOOL;                       (* 故障锁存位 / Latched fault *)
    _bClog     : BOOL;                       (* 堵塞锁存量 / Clogged latch internal *)
    _bCfgBad   : BOOL;                       (* 组态非法当拍量 / Illegal config this scan *)
    _bFin      : BOOL;                       (* 入参有限性当拍量 / Input finiteness *)
    _bHighNow  : BOOL;                       (* 压差超阈值当拍量 / High pressure this scan *)
    rtReset    : R_TRIG;                     (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonHigh    : TON;                        (* 高压差确认定时器，段 0 无条件刷新 / Confirm timer *)
    tonPulseOn : TON;                        (* 脉冲阀开启定时器，段 0 无条件刷新 / Pulse on timer *)
    tonPulseOff : TON;                       (* 脉冲间隔定时器，段 0 无条件刷新 / Pulse off timer *)
    _udiPulses : UDINT;                      (* 脉冲计数内部量 [-] / Pulse counter internal *)
    _bPulseCmd : BOOL;                       (* 脉冲阀内部指令 / Pulse command internal *)
END_VAR
VAR CONSTANT
    MDE_EPS      : REAL := 1.0E-3;           (* 压差容差 [Pa] / Pressure epsilon *)
    MDE_PRESS_MAX : REAL := 20000.0;         (* 压差可表上限 [Pa] / Pressure ceiling *)
    MDE_PULSE_MAX : INT := 20;               (* 连喷次数可置信上限 [-] / Pulse count ceiling *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7 / FB50-1①） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fDiffPress <> fDiffPress) OR ((fDiffPress - fDiffPress) <> (fDiffPress - fDiffPress)) THEN
    _bFin := FALSE;                                                              (* 压差非有限 / Non-finite pressure *)
END_IF
IF (fDiffHigh <> fDiffHigh) OR ((fDiffHigh - fDiffHigh) <> (fDiffHigh - fDiffHigh)) THEN
    _bFin := FALSE;                                                              (* 清灰阈值非有限 / Non-finite threshold *)
END_IF
IF (fDiffLow <> fDiffLow) OR ((fDiffLow - fDiffLow) <> (fDiffLow - fDiffLow)) THEN
    _bFin := FALSE;                                                              (* 目标压差非有限 / Non-finite target *)
END_IF
_bCfgBad := (tHighConfirm <= T#0MS) OR (tPulseOn <= T#0MS) OR (tPulseOff <= T#0MS)  (* 三个时间窗须为正 / Positive windows *)
            OR (nMaxPulse < 1) OR (nMaxPulse > MDE_PULSE_MAX)                    (* 连喷次数区间 / Pulse count range *)
            OR (fDiffHigh <= fDiffLow + MDE_EPS)                                 (* 阈值须高于目标 / Threshold above target *)
            OR (fDiffHigh > MDE_PRESS_MAX);                                      (* 阈值可表性 / Threshold ceiling *)
_bHighNow := (_bFin = TRUE) AND (fDiffPress > fDiffHigh);                        (* 高压差当拍判据（非有限不触发） / High pressure *)
tonHigh(IN := _bHighNow AND bEnable AND (NOT _bFault), PT := tHighConfirm);      (* 确认窗无条件刷新 / Confirm window *)
tonPulseOn(IN := _bPulseCmd, PT := tPulseOn);                                    (* 脉冲开启窗无条件刷新 / Pulse on window *)
tonPulseOff(IN := (NOT _bPulseCmd) AND (_eState = E_DL_DustExtractState.ePulse), PT := tPulseOff);  (* 脉冲间隔窗无条件刷新 / Pulse off window *)

(* 段 1：单拍量预清零（R107：堵塞锁存与计数属保持量，不入本段） *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：复位沿处理（作用域：清堵塞锁存 + 清计数 + 清故障 + 迁 eIdle，R311 逐项声明） *)
IF rtReset.Q THEN
    _bClog := FALSE;                                                             (* 清堵塞锁存 / Clear clog latch *)
    _udiPulses := 0;                                                             (* 清脉冲计数 / Clear pulse counter *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_DustExtractCause.eNone;                                      (* 清成因 / Clear cause *)
    _eState := E_DL_DustExtractState.eIdle;                                      (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_DustExtractCause.eCfgIllegal;                            (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_DustExtractCause.eNonFinite;                             (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_DustExtractState.eFault;                                     (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_DustExtractState.eIdle:                                                 (* 未使能：脉冲阀关、锁存清零（R20） *)
        _bPulseCmd := FALSE;                                                     (* 脉冲阀关 / Valve closed *)
        _bClog := FALSE;                                                         (* 撤使能清堵塞锁存 / Clear clog on disable *)
        _udiPulses := 0;                                                         (* 清脉冲计数 / Clear counter *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_DustExtractState.eFilter;                            (* 进入过滤相（带闸位复检） / Enter filtering *)
        END_IF
    E_DL_DustExtractState.eFilter:                                               (* 过滤运行：等高压差确认 *)
        _bPulseCmd := FALSE;                                                     (* 脉冲阀关 / Valve closed *)
        _udiPulses := 0;                                                         (* 非清灰相计数归零 / Counter idle *)
        IF NOT bEnable THEN
            _eState := E_DL_DustExtractState.eIdle;                              (* 撤使能回空闲 / Back to idle *)
        ELSIF tonHigh.Q THEN
            _eState := E_DL_DustExtractState.ePulse;                             (* 确认成立即清灰 / To pulse *)
        END_IF
    E_DL_DustExtractState.ePulse:                                                (* 脉冲清灰：喷/停交替，达次数判堵塞 *)
        IF NOT bEnable THEN
            _eState := E_DL_DustExtractState.eIdle;                              (* 撤使能回空闲 / Back to idle *)
        ELSIF fDiffPress <= fDiffLow THEN
            _udiPulses := 0;                                                     (* 压差回落达标：清计数回过滤 / Target reached *)
            _eState := E_DL_DustExtractState.eFilter;                            (* 回过滤相 / Back to filtering *)
        ELSE
            IF tonPulseOn.Q THEN
                _bPulseCmd := FALSE;                                             (* 喷吹到时关阀（脉冲宽度由 tPulseOn 定） / Close valve *)
            ELSE
                _bPulseCmd := TRUE;                                              (* 喷吹窗内开阀 / Open valve *)
            END_IF
            IF tonPulseOff.Q AND (_udiPulses < 65535) THEN
                _udiPulses := _udiPulses + 1;                                    (* 每个间隔累计一次喷吹 / Count pulse *)
            END_IF
            IF (_udiPulses >= INT_TO_UDINT(nMaxPulse)) AND (fDiffPress > fDiffHigh) THEN
                _bClog := TRUE;                                                  (* 连喷无效：判滤袋堵塞 / Filter clogged *)
                _bFault := TRUE;                                                 (* 锁存故障位 / Latch fault *)
                _eCause := E_DL_DustExtractCause.eClogged;                       (* 归因：滤袋堵塞 / Clogged *)
                _eState := E_DL_DustExtractState.eFault;                         (* 迁故障相 / To fault *)
            END_IF
        END_IF
    E_DL_DustExtractState.eFault:                                                (* 故障相：锁存回放，仅复位沿出 *)
        _bPulseCmd := FALSE;                                                     (* 故障相脉冲阀关 / Valve closed *)
        IF NOT bEnable THEN
            _eState := E_DL_DustExtractState.eIdle;                              (* 撤使能可解除（R152 可达路径） / Released by disable *)
        END_IF
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_DustExtractState.eFault;                                 (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_DustExtractCause.ePhaseBad;                              (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：统一出口闸（唯一裁决点；故障/堵塞/未使能时全关，R19/R22） *)
IF _bFault OR _bClog OR (NOT bEnable) THEN
    bPulseValve := FALSE;                                                        (* 安全侧：脉冲阀关 / Safe close *)
    bFanPermit := FALSE;                                                         (* 安全侧：风机许可撤销 / Fan revoked *)
    fDiffOut := 0.0;                                                             (* 安全侧：压差回读写字面量 / Safe literal *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    bPulseValve := _bPulseCmd;                                                   (* 脉冲阀指令 [-] / Pulse valve *)
    bFanPermit := TRUE;                                                          (* 过滤相许可风机运行 / Fan permit *)
    fDiffOut := fDiffPress;                                                      (* 压差回读 [Pa] / Pressure readback *)
    bValid := _bFin;                                                             (* 有限拍方为有效 / Valid when finite *)
END_IF
bFilterClogged := _bClog;                                                        (* 堵塞锁存出口 [-] / Clog latch outlet *)
udiPulseCnt := _udiPulses;                                                       (* 脉冲计数出口 [-] / Pulse counter outlet *)

(* 段 6：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_DustExtractState.eFault) THEN
    _eState := E_DL_DustExtractState.eFault;                                     (* 补迁故障相 / Force fault *)
END_IF

(* 段 7：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
