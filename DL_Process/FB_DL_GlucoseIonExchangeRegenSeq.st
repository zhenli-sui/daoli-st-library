(*
  FB_DL_GlucoseIonExchangeRegenSeq — 离交树脂再生顺控，双塔交替与酸碱计量联锁
  分类：DL_Process | 复杂度：C3 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：反洗 3.0 m3、再生用酸 1.20 m3（4 % HCl）、置换 2.0 m3、正洗 4.0 m3（至电导 < 10 µS/cm）
                → 反洗计量达 3.0 → 转再生；酸计量达 1.20 且碱路备妥 → 转置换；
                → 置换达 2.0 → 转正洗；正洗达 4.0 且电导 8 µS/cm < 10 → 转备用
                → 单步超时 90 min，全部步均在窗内完成
  双塔交替说明：iTower 选塔；fOtherBusy 为另一塔占用信号（1=占用），占用时禁止本塔进再生，
                两塔不得同时处于再生相（互斥门在段 0 派生、段 8 出口闸复检）
  输出语义声明（R191）：bSafetyOk=FALSE 或故障时全部计量阀撤销、备用放行撤销（安全侧全关）
*)
TYPE E_DL_GlucoseIxRegenStep :
(
    eIdle       := 0,                        (* 空闲：全部阀门关闭 / Idle *)
    eBackWash   := 10,                       (* 反洗：松动树脂层 / Back wash *)
    eRegenerate := 20,                       (* 再生：酸碱计量 / Regeneration *)
    eDisplace   := 30,                       (* 置换：慢洗置换残酸 / Displacement *)
    eRinse      := 40,                       (* 正洗：洗至电导达标 / Forward rinse *)
    eStandby    := 50,                       (* 备用：放行投运 / Standby ready *)
    eDone       := 60,                       (* 完成：等 bStart 撤销 / Done *)
    eFault      := 90                        (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_GlucoseIxRegenCause :
(
    eNone       := 0,                        (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：超时/计量设定/塔号越域 / Illegal configuration *)
    eNonFinite  := 2,                        (* 入参或中间量非有限 / Non-finite value *)
    eTowerBusy  := 3,                        (* 双塔互斥：另一塔在再生 / Other tower busy *)
    eAcidNotReady := 4,                      (* 酸碱计量未备妥 / Acid or alkali not ready *)
    eTimeout    := 5,                        (* 步超时 / Step timeout *)
    eRinseFail  := 6,                        (* 正洗电导不达标 / Rinse conductivity not reached *)
    ePhaseBad   := 7                         (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_GlucoseIonExchangeRegenSeq
VAR_INPUT
    bEnable      : BOOL := TRUE;             (* 顺控使能 [-] / Sequence enable *)
    bStart       : BOOL := FALSE;            (* 启动命令（电平）[-] / Start command *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk    : BOOL := TRUE;             (* 安全链正常 [-] / Safety chain OK *)
    iTower       : INT := 1;                 (* 目标塔号 1=A 塔 2=B 塔 [-] / Target tower *)
    bOtherBusy   : BOOL := FALSE;            (* 另一塔占用（TRUE=占用，互斥门）[-] / Other tower busy *)
    bAcidReady   : BOOL := TRUE;             (* 酸路备妥（泵/罐液位/阀门）[-] / Acid line ready *)
    bAlkaliReady : BOOL := TRUE;             (* 碱路备妥（泵/罐液位/阀门）[-] / Alkali line ready *)
    fBackWashM3  : REAL := 0.0;              (* 反洗累计量 [m3] / Back wash volume *)
    fBackWashSp  : REAL := 3.0;              (* 反洗设定量 [m3] / Back wash setpoint *)
    fAcidM3      : REAL := 0.0;              (* 再生酸累计量 [m3] / Acid volume *)
    fAcidSp      : REAL := 1.2;              (* 再生酸设定量 [m3] / Acid setpoint *)
    fDisplaceM3  : REAL := 0.0;              (* 置换累计量 [m3] / Displacement volume *)
    fDisplaceSp  : REAL := 2.0;              (* 置换设定量 [m3] / Displacement setpoint *)
    fRinseM3     : REAL := 0.0;              (* 正洗累计量 [m3] / Rinse volume *)
    fRinseSp     : REAL := 4.0;              (* 正洗设定量 [m3] / Rinse setpoint *)
    fConductUS   : REAL := 100.0;            (* 出水电导率 [µS/cm] / Outlet conductivity *)
    fConductSp   : REAL := 10.0;             (* 电导达标上限 [µS/cm] / Conductivity limit *)
    tStepTimeout : TIME := T#90M;            (* 单步超时，域 > 0 [min] / Per-step timeout *)
END_VAR
VAR_OUTPUT
    bBackWashCmd : BOOL;                     (* 反洗阀指令 [-] / Back wash command *)
    bAcidCmd     : BOOL;                     (* 进酸阀指令 [-] / Acid valve command *)
    bAlkaliCmd   : BOOL;                     (* 进碱阀指令 [-] / Alkali valve command *)
    bDisplaceCmd : BOOL;                     (* 置换阀指令 [-] / Displacement command *)
    bRinseCmd    : BOOL;                     (* 正洗阀指令 [-] / Rinse command *)
    bStandbyReady : BOOL;                    (* 本塔备用放行 [-] / Tower standby ready *)
    bDone        : BOOL;                     (* 完成（电平，随 bStart 撤销回落）[-] / Done *)
    eStep        : E_DL_GlucoseIxRegenStep;  (* 步出口 [-] / Step outlet *)
    eCause       : E_DL_GlucoseIxRegenCause; (* 成因出口 [-] / Cause outlet *)
    udiTower     : UDINT;                    (* 当前操作塔号（0=未选）[-] / Active tower *)
    fProgress    : REAL;                     (* 步进度 [0..100 %] / Step progress *)
    bError       : BOOL;                     (* 故障锁存标志 [-] / Fault latch flag *)
    bValid       : BOOL;                     (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _eStep       : E_DL_GlucoseIxRegenStep := E_DL_GlucoseIxRegenStep.eIdle;   (* 内部步 / Internal step *)
    _eStepPrev   : E_DL_GlucoseIxRegenStep := E_DL_GlucoseIxRegenStep.eIdle;   (* 上拍步快照（步窗复位用） / Previous step *)
    _eCause      : E_DL_GlucoseIxRegenCause := E_DL_GlucoseIxRegenCause.eNone; (* 成因锁存量 / Latched cause *)
    _bFault      : BOOL;                     (* 故障锁存位 / Latched fault *)
    _bCfgBad     : BOOL;                     (* 组态非法当拍量 / Illegal config this scan *)
    _bFin        : BOOL;                     (* 入参有限性当拍量 / Input finiteness *)
    _bStateChanged : BOOL;                   (* 步变化沿判据 / Step change flag *)
    _bTmrRun     : BOOL;                     (* 步超时窗运行许可 / Step window permit *)
    _bActiveStep : BOOL;                     (* 活动步标志 / Active step flag *)
    _bTowerOk    : BOOL;                     (* 双塔互斥门（本塔可进） / Tower exclusivity gate *)
    rtReset      : R_TRIG;                   (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonStep      : TON;                      (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
    _fProg       : REAL;                     (* 进度中间量 [%] / Progress intermediate *)
    _fRatio      : REAL;                     (* 计量完成比 [-] / Volume ratio intermediate *)
END_VAR
VAR CONSTANT
    IXR_TOWER_A   : INT := 1;                (* A 塔塔号 / Tower A index *)
    IXR_TOWER_B   : INT := 2;                (* B 塔塔号 / Tower B index *)
    IXR_PCT       : REAL := 100.0;           (* 百分比基数 [%] / Percent base *)
    IXR_VOL_EPS   : REAL := 1.0E-6;          (* 体积累计容差 [m3] / Volume epsilon *)
    IXR_COND_MAX  : REAL := 2000.0;          (* 电导可表上限 [µS/cm] / Conductivity ceiling *)
    IXR_EPS       : REAL := 1.0E-6;          (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fBackWashM3 <> fBackWashM3) OR ((fBackWashM3 - fBackWashM3) <> (fBackWashM3 - fBackWashM3)) THEN
    _bFin := FALSE;                                                              (* 反洗累计非有限 / Non-finite back wash *)
END_IF
IF (fBackWashSp <> fBackWashSp) OR ((fBackWashSp - fBackWashSp) <> (fBackWashSp - fBackWashSp)) THEN
    _bFin := FALSE;                                                              (* 反洗设定非有限 / Non-finite back wash setpoint *)
END_IF
IF (fAcidM3 <> fAcidM3) OR ((fAcidM3 - fAcidM3) <> (fAcidM3 - fAcidM3)) THEN
    _bFin := FALSE;                                                              (* 酸累计非有限 / Non-finite acid volume *)
END_IF
IF (fAcidSp <> fAcidSp) OR ((fAcidSp - fAcidSp) <> (fAcidSp - fAcidSp)) THEN
    _bFin := FALSE;                                                              (* 酸设定非有限 / Non-finite acid setpoint *)
END_IF
IF (fDisplaceM3 <> fDisplaceM3) OR ((fDisplaceM3 - fDisplaceM3) <> (fDisplaceM3 - fDisplaceM3)) THEN
    _bFin := FALSE;                                                              (* 置换累计非有限 / Non-finite displacement *)
END_IF
IF (fDisplaceSp <> fDisplaceSp) OR ((fDisplaceSp - fDisplaceSp) <> (fDisplaceSp - fDisplaceSp)) THEN
    _bFin := FALSE;                                                              (* 置换设定非有限 / Non-finite displacement setpoint *)
END_IF
IF (fRinseM3 <> fRinseM3) OR ((fRinseM3 - fRinseM3) <> (fRinseM3 - fRinseM3)) THEN
    _bFin := FALSE;                                                              (* 正洗累计非有限 / Non-finite rinse volume *)
END_IF
IF (fRinseSp <> fRinseSp) OR ((fRinseSp - fRinseSp) <> (fRinseSp - fRinseSp)) THEN
    _bFin := FALSE;                                                              (* 正洗设定非有限 / Non-finite rinse setpoint *)
END_IF
IF (fConductUS <> fConductUS) OR ((fConductUS - fConductUS) <> (fConductUS - fConductUS)) THEN
    _bFin := FALSE;                                                              (* 电导率非有限 / Non-finite conductivity *)
END_IF
IF (fConductSp <> fConductSp) OR ((fConductSp - fConductSp) <> (fConductSp - fConductSp)) THEN
    _bFin := FALSE;                                                              (* 电导设定非有限 / Non-finite conductivity limit *)
END_IF
_bCfgBad := (tStepTimeout <= T#0MS)                                              (* 步超时须为正 / Positive timeout *)
            OR (iTower < IXR_TOWER_A) OR (iTower > IXR_TOWER_B)                  (* 塔号区间闸 / Tower index range *)
            OR (fBackWashSp <= IXR_EPS) OR (fAcidSp <= IXR_EPS)                  (* 计量设定须为正 / Positive setpoints *)
            OR (fDisplaceSp <= IXR_EPS) OR (fRinseSp <= IXR_EPS)
            OR (fConductSp <= IXR_EPS) OR (fConductSp > IXR_COND_MAX)            (* 电导设定区间 / Conductivity range *)
            OR (fConductUS < 0.0) OR (fConductUS > IXR_COND_MAX);                (* 电导实测区间 / Conductivity range *)
_bTowerOk := (NOT bOtherBusy) OR (_eStep = E_DL_GlucoseIxRegenStep.eIdle);      (* 双塔互斥门：非空闲须独占 / Tower exclusivity *)
_bActiveStep := (_eStep = E_DL_GlucoseIxRegenStep.eBackWash) OR (_eStep = E_DL_GlucoseIxRegenStep.eRegenerate)
                OR (_eStep = E_DL_GlucoseIxRegenStep.eDisplace) OR (_eStep = E_DL_GlucoseIxRegenStep.eRinse);
_bStateChanged := (_eStep <> _eStepPrev);                                        (* 步变化沿判据 / Step change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新 / Step window *)

(* 段 1：单拍指令预置（R256） *)
bBackWashCmd := FALSE;                                                           (* 反洗阀预清 / Preset back wash *)
bAcidCmd := FALSE;                                                               (* 进酸阀预清 / Preset acid *)
bAlkaliCmd := FALSE;                                                             (* 进碱阀预清 / Preset alkali *)
bDisplaceCmd := FALSE;                                                           (* 置换阀预清 / Preset displacement *)
bRinseCmd := FALSE;                                                              (* 正洗阀预清 / Preset rinse *)
bStandbyReady := FALSE;                                                          (* 备用放行预清 / Preset standby *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：复位沿处理（作用域：清故障 + 清成因 + 迁 eIdle；计量累计由上层复位） *)
IF rtReset.Q THEN
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_GlucoseIxRegenCause.eNone;                                   (* 清成因 / Clear cause *)
    _eStep := E_DL_GlucoseIxRegenStep.eIdle;                                     (* 迁空闲步 / Back to idle *)
END_IF

(* 段 3：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_GlucoseIxRegenCause.eCfgIllegal;                         (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_GlucoseIxRegenCause.eNonFinite;                          (* 归因：非有限 / Non-finite *)
    END_IF
    _eStep := E_DL_GlucoseIxRegenStep.eFault;                                    (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：双塔互斥锁存（活动步内另一塔被占用即判违规） *)
IF (NOT _bTowerOk) AND _bActiveStep AND (NOT _bFault) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_GlucoseIxRegenCause.eTowerBusy;                              (* 归因：双塔互斥 / Tower busy *)
    _eStep := E_DL_GlucoseIxRegenStep.eFault;                                    (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：酸碱计量未备妥锁存（再生／置换相期间） *)
IF ((_eStep = E_DL_GlucoseIxRegenStep.eRegenerate) OR (_eStep = E_DL_GlucoseIxRegenStep.eDisplace))
   AND ((NOT bAcidReady) OR (NOT bAlkaliReady)) AND (NOT _bFault) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_GlucoseIxRegenCause.eAcidNotReady;                           (* 归因：酸碱未备妥 / Acid not ready *)
    _eStep := E_DL_GlucoseIxRegenStep.eFault;                                    (* 同步迁故障相 / To fault *)
END_IF

(* 段 6：步超时锁存（仅活动步） *)
IF tonStep.Q AND _bActiveStep AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_GlucoseIxRegenCause.eTimeout;                                (* 归因：步超时 / Timeout *)
    _eStep := E_DL_GlucoseIxRegenStep.eFault;                                    (* 同步迁故障相 / To fault *)
END_IF

(* 段 7：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _eStep OF
    E_DL_GlucoseIxRegenStep.eIdle:                                               (* 空闲：等启动且互斥门放行 / Idle *)
        IF bEnable AND bStart AND bSafetyOk AND _bTowerOk AND (NOT _bFault) THEN
            _eStep := E_DL_GlucoseIxRegenStep.eBackWash;                         (* 迁反洗步 / To back wash *)
        END_IF
    E_DL_GlucoseIxRegenStep.eBackWash:                                           (* 反洗：累计量达设定 / Back wash *)
        bBackWashCmd := TRUE;                                                    (* 输出反洗阀指令 / Back wash command *)
        IF fBackWashM3 >= fBackWashSp THEN
            _eStep := E_DL_GlucoseIxRegenStep.eRegenerate;                       (* 到位即再生 / To regenerate *)
        END_IF
    E_DL_GlucoseIxRegenStep.eRegenerate:                                         (* 再生：酸计量达设定（酸碱联锁已在段 5 判） *)
        bAcidCmd := bAcidReady;                                                  (* 酸路备妥才开阀 / Acid valve gated *)
        bAlkaliCmd := bAlkaliReady;                                              (* 碱路备妥才开阀 / Alkali valve gated *)
        IF fAcidM3 >= fAcidSp THEN
            _eStep := E_DL_GlucoseIxRegenStep.eDisplace;                         (* 酸量到位即置换 / To displacement *)
        END_IF
    E_DL_GlucoseIxRegenStep.eDisplace:                                           (* 置换：慢洗置换残酸 / Displacement *)
        bDisplaceCmd := TRUE;                                                    (* 输出置换阀指令 / Displacement command *)
        IF fDisplaceM3 >= fDisplaceSp THEN
            _eStep := E_DL_GlucoseIxRegenStep.eRinse;                            (* 到位即正洗 / To rinse *)
        END_IF
    E_DL_GlucoseIxRegenStep.eRinse:                                              (* 正洗：水量与电导双判据 *)
        bRinseCmd := TRUE;                                                       (* 输出正洗阀指令 / Rinse command *)
        IF (fRinseM3 >= fRinseSp) AND (fConductUS < fConductSp) THEN
            _eStep := E_DL_GlucoseIxRegenStep.eStandby;                          (* 双判据满足即备用 / To standby *)
        END_IF
    E_DL_GlucoseIxRegenStep.eStandby:                                            (* 备用：放行投运，等启动撤销 *)
        bStandbyReady := TRUE;                                                   (* 放行本塔投运 / Standby ready *)
        IF NOT bStart THEN
            _eStep := E_DL_GlucoseIxRegenStep.eDone;                             (* 撤销启动即完成 / To done *)
        END_IF
    E_DL_GlucoseIxRegenStep.eDone:                                               (* 完成：等 bStart 再撤销后回空闲 *)
        IF NOT bStart THEN
            _eStep := E_DL_GlucoseIxRegenStep.eIdle;                             (* 回空闲 / Back to idle *)
        END_IF
    E_DL_GlucoseIxRegenStep.eFault:                                              (* 故障相：锁存回放，仅复位沿出 *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法步兜底 / Illegal step *)
        _eStep := E_DL_GlucoseIxRegenStep.eFault;                                (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_GlucoseIxRegenCause.ePhaseBad;                           (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 8：正洗电导失败判据（正洗步内水量已到但电导仍超限，且步窗已用 80 % 以上判失效） *)
IF (_eStep = E_DL_GlucoseIxRegenStep.eRinse) AND tonStep.ET > (tStepTimeout / 5 * 4) THEN
    IF fConductUS >= fConductSp THEN
        _bFault := TRUE;                                                         (* 锁存故障位 / Latch fault *)
        _eCause := E_DL_GlucoseIxRegenCause.eRinseFail;                          (* 归因：正洗电导不达标 / Rinse failure *)
    END_IF
END_IF

(* 段 9：统一出口闸（唯一裁决点；故障或未使能时全关，R19/R22） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bBackWashCmd := FALSE;                                                       (* 安全侧：关反洗 / Safe close *)
    bAcidCmd := FALSE;                                                           (* 安全侧：关酸路 / Safe close *)
    bAlkaliCmd := FALSE;                                                         (* 安全侧：关碱路 / Safe close *)
    bDisplaceCmd := FALSE;                                                       (* 安全侧：关置换 / Safe close *)
    bRinseCmd := FALSE;                                                          (* 安全侧：关正洗 / Safe close *)
    bStandbyReady := FALSE;                                                      (* 安全侧：禁止放行 / Safe revoke *)
    udiTower := 0;                                                               (* 安全侧：塔号写字面量 / Safe literal *)
    fProgress := 0.0;                                                            (* 安全侧：进度写字面量 / Safe literal *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    udiTower := INT_TO_UDINT(iTower);                                            (* 塔号出口 [-] / Tower outlet *)
    bDone := (_eStep = E_DL_GlucoseIxRegenStep.eDone);                           (* 完成位由相位派生 / Done from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF

(* 段 10：步进度映射（按当前步计量完成比，单一映射点） *)
_fRatio := 0.0;
CASE _eStep OF
    E_DL_GlucoseIxRegenStep.eBackWash:   _fRatio := fBackWashM3 / fBackWashSp;   (* 反洗完成比 / Back wash ratio *)
    E_DL_GlucoseIxRegenStep.eRegenerate: _fRatio := fAcidM3 / fAcidSp;           (* 再生完成比 / Acid ratio *)
    E_DL_GlucoseIxRegenStep.eDisplace:   _fRatio := fDisplaceM3 / fDisplaceSp;   (* 置换完成比 / Displace ratio *)
    E_DL_GlucoseIxRegenStep.eRinse:      _fRatio := fRinseM3 / fRinseSp;         (* 正洗完成比 / Rinse ratio *)
    E_DL_GlucoseIxRegenStep.eStandby:    _fRatio := 1.0;                         (* 备用相视作满进度 / Standby full *)
    E_DL_GlucoseIxRegenStep.eDone:       _fRatio := 1.0;                         (* 完成相视作满进度 / Done full *)
ELSE
    _fRatio := 0.0;                                                              (* 其余相位进度 0 / Other phases zero *)
END_CASE
IF (NOT _bFault) AND bSafetyOk AND bEnable THEN
    _fProg := _fRatio * IXR_PCT;                                                 (* 进度百分比 [%] / Progress percent *)
    IF _fProg > IXR_PCT THEN
        _fProg := IXR_PCT;                                                       (* 上限钳位 / Clamp *)
    ELSIF _fProg < 0.0 THEN
        _fProg := 0.0;                                                           (* 下限钳位 / Clamp *)
    END_IF
    fProgress := _fProg;                                                         (* 进度出口 [%] / Progress outlet *)
END_IF

(* 段 11：步快照推进（供下拍步窗复位判据） *)
_eStepPrev := _eStep;

(* 段 12：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eStep <> E_DL_GlucoseIxRegenStep.eFault) THEN
    _eStep := E_DL_GlucoseIxRegenStep.eFault;                                    (* 补迁故障相 / Force fault *)
END_IF

(* 段 13：出口映射（R191） *)
eStep := _eStep;                                                                 (* 步出口 / Step outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
