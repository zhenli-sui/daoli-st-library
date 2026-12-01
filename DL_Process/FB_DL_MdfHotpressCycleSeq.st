(*
  FB_DL_MdfHotpressCycleSeq — 热压机周期顺控，含垫板超温与合模不到位联锁、中途退让
  分类：DL_Process | 复杂度：C4 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：板厚 18 mm，单位热压时间 0.5 min/mm → 保压 9.0 min；
                闭合 25 s、排气 3 次（每次 6 s）、卸压 20 s、装板 30 s、出板 30 s，
                整周期约 12.5 min；单步超时 15 min，保压窗 9 min 均不触发超时
  同拍双窗配比约束（R100）：tonStep 为步超时窗（15 min），tonHold 为保压窗（9 min），
                              约束 tHoldTime < tStepTimeout，违反即组态故障
  联锁与退让：① 垫板温度 fPlatenTemp > fPlatenTempMax → 当拍迁 eRetreat 并撤销热压/加压；
              ② 闭合相驻留超时且 bCloseLimit 未到 → 判合模不到位，锁存故障成因并迁 eFault（不走退让相）；
              eRetreat 相保守压力、等 bReset 或 bEnable 撤销后退回 eIdle
  输出语义声明（R191）：bSafetyOk=FALSE 或故障时全部动作撤销、压力指令降为 0.0 MPa（安全侧）
*)
TYPE E_DL_MdfPressCyclePhase :
(
    eIdle       := 0,                        (* 空闲：全部动作撤销 / Idle *)
    eLoad       := 10,                       (* 装板：垫板进机 / Loading *)
    eClose      := 20,                       (* 闭合：压机快闭至合模限位 / Closing *)
    eBreathe    := 30,                       (* 排气：闭合后排汽若干次 / Breathing *)
    eHold       := 40,                       (* 保压：至固化因子达标 / Holding *)
    eDecompress := 50,                       (* 卸压：分级卸压 / Decompressing *)
    eUnload     := 60,                       (* 出板：垫板出机 / Unloading *)
    eDone       := 70,                       (* 完成：等 bStart 撤销 / Done *)
    eRetreat    := 80,                       (* 中途退让：保守压力、等复位 / Mid-cycle retreat *)
    eFault      := 90                        (* 故障锁存相 / Fault latched *)
);
END_TYPE

TYPE E_DL_MdfPressCycleCause :
(
    eNone        := 0,                       (* 无故障成因 / No cause *)
    eCfgIllegal  := 1,                       (* 组态非法：超时/温度阈值/压力设定越域 / Illegal configuration *)
    eNonFinite   := 2,                       (* 入参或中间量非有限 / Non-finite value *)
    ePlatenOverTemp := 3,                    (* 垫板超温 / Platen over-temperature *)
    eCloseIncomplete := 4,                   (* 合模不到位 / Closing incomplete *)
    eTimeout     := 5,                       (* 步超时 / Step timeout *)
    ePhaseBad    := 6                        (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_MdfHotpressCycleSeq
VAR_INPUT
    bEnable      : BOOL := TRUE;             (* 顺控使能 [-] / Sequence enable *)
    bStart       : BOOL := FALSE;            (* 启动命令（电平）[-] / Start command *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bSafetyOk    : BOOL := TRUE;             (* 安全链正常（FALSE=急停/光幕）[-] / Safety chain OK *)
    bBoardLoaded : BOOL := FALSE;            (* 垫板装板到位反馈 [-] / Board loaded feedback *)
    bCloseLimit  : BOOL := FALSE;            (* 合模到位限位 [-] / Closing limit *)
    bBreatheDone : BOOL := FALSE;            (* 排气完成反馈 [-] / Breathing done feedback *)
    bUnloadDone  : BOOL := FALSE;            (* 出板完成反馈 [-] / Unload done feedback *)
    fPlatenTemp  : REAL := 25.0;             (* 垫板温度实测 [℃] / Platen temperature *)
    fPlatenTempMax : REAL := 210.0;          (* 垫板温度上限（超温联锁）[℃] / Platen temperature limit *)
    fPressSp     : REAL := 3.2;              (* 保压压力设定 [MPa] / Holding pressure setpoint *)
    fPressMin    : REAL := 0.0;              (* 压力指令下限 [MPa] / Pressure lower limit *)
    fPressMax    : REAL := 6.0;              (* 压力指令上限 [MPa] / Pressure upper limit *)
    tStepTimeout : TIME := T#15M;            (* 单步超时，域 > 0 [min] / Per-step timeout *)
    tHoldTime    : TIME := T#9M;             (* 保压时间，域 > 0 [min] / Holding time *)
END_VAR
VAR_OUTPUT
    bLoadCmd       : BOOL;                   (* 装板指令 [-] / Load command *)
    bCloseCmd      : BOOL;                   (* 闭合指令 [-] / Close command *)
    bBreatheCmd    : BOOL;                   (* 排气指令 [-] / Breathe command *)
    bUnloadCmd     : BOOL;                   (* 出板指令 [-] / Unload command *)
    fPressCmd      : REAL;                   (* 压力指令 [MPa] / Pressure command *)
    bDone          : BOOL;                   (* 周期完成（电平，随 bStart 撤销回落）[-] / Cycle done *)
    bRetreated     : BOOL;                   (* 已中途退让 [-] / Retreated *)
    bOverTemp      : BOOL;                   (* 垫板超温锁存 [-] / Over-temperature latch *)
    ePhase         : E_DL_MdfPressCyclePhase;    (* 相位出口 [-] / Phase outlet *)
    eCause         : E_DL_MdfPressCycleCause;    (* 成因出口 [-] / Cause outlet *)
    udiStep        : UDINT;                  (* 当前步号 [-] / Current step number *)
    bError         : BOOL;                   (* 故障锁存标志 [-] / Fault latch flag *)
    bValid         : BOOL;                   (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _ePhase       : E_DL_MdfPressCyclePhase := E_DL_MdfPressCyclePhase.eIdle;   (* 内部相位 / Internal phase *)
    _ePhasePrev   : E_DL_MdfPressCyclePhase := E_DL_MdfPressCyclePhase.eIdle;   (* 上拍相位快照（步窗复位用） / Previous phase *)
    _eCause       : E_DL_MdfPressCycleCause := E_DL_MdfPressCycleCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault       : BOOL;                    (* 故障锁存位 / Latched fault *)
    _bOverTemp    : BOOL;                    (* 超温锁存量 / Over-temp latch internal *)
    _bCfgBad      : BOOL;                    (* 组态非法当拍量 / Illegal config this scan *)
    _bFin         : BOOL;                    (* 入参有限性当拍量 / Input finiteness *)
    _bStateChanged : BOOL;                   (* 相位变化沿判据 / Phase change flag *)
    _bTmrRun      : BOOL;                    (* 步超时窗运行许可 / Step window permit *)
    _bActiveStep  : BOOL;                    (* 活动步标志 / Active step flag *)
    _bHoldRun     : BOOL;                    (* 保压窗运行许可 / Hold window permit *)
    rtReset       : R_TRIG;                  (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonStep       : TON;                     (* 步超时定时器，段 0 无条件刷新 / Step timeout timer *)
    tonHold       : TON;                     (* 保压定时器，段 0 无条件刷新 / Hold timer *)
    _fPress       : REAL;                    (* 压力候选 [MPa] / Pressure candidate *)
END_VAR
VAR CONSTANT
    MPC_TEMP_MAX  : REAL := 400.0;           (* 温度可表上限 [℃] / Temperature ceiling *)
    MPC_EPS       : REAL := 1.0E-6;          (* 实数容差 [-] / Epsilon *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7 / FB50-1①） *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fPlatenTemp <> fPlatenTemp) OR ((fPlatenTemp - fPlatenTemp) <> (fPlatenTemp - fPlatenTemp)) THEN
    _bFin := FALSE;                                                              (* 垫板温度非有限 / Non-finite platen temperature *)
END_IF
IF (fPlatenTempMax <> fPlatenTempMax) OR ((fPlatenTempMax - fPlatenTempMax) <> (fPlatenTempMax - fPlatenTempMax)) THEN
    _bFin := FALSE;                                                              (* 温度上限非有限 / Non-finite temperature limit *)
END_IF
IF (fPressSp <> fPressSp) OR ((fPressSp - fPressSp) <> (fPressSp - fPressSp)) THEN
    _bFin := FALSE;                                                              (* 压力设定非有限 / Non-finite pressure setpoint *)
END_IF
IF (fPressMin <> fPressMin) OR ((fPressMin - fPressMin) <> (fPressMin - fPressMin)) THEN
    _bFin := FALSE;                                                              (* 压力下限非有限 / Non-finite lower limit *)
END_IF
IF (fPressMax <> fPressMax) OR ((fPressMax - fPressMax) <> (fPressMax - fPressMax)) THEN
    _bFin := FALSE;                                                              (* 压力上限非有限 / Non-finite upper limit *)
END_IF
_bCfgBad := ((fPressMax - fPressMin) <= MPC_EPS)                                 (* 量程颠倒 / Range inversion *)
            OR (fPressSp <= 0.0) OR (fPressSp < fPressMin) OR (fPressSp > fPressMax)   (* 压力设定区间 / Pressure range *)
            OR (fPlatenTempMax <= 0.0) OR (fPlatenTempMax > MPC_TEMP_MAX)        (* 温度上限区间 / Temperature limit *)
            OR (tStepTimeout <= T#0MS)                                           (* 步超时须为正 / Positive step timeout *)
            OR (tHoldTime <= T#0MS)                                              (* 保压窗须为正 / Positive hold time *)
            OR (tHoldTime >= tStepTimeout);                                      (* 双窗配比（R100） / Window ratio *)
_bActiveStep := (_ePhase = E_DL_MdfPressCyclePhase.eLoad) OR (_ePhase = E_DL_MdfPressCyclePhase.eClose)
                OR (_ePhase = E_DL_MdfPressCyclePhase.eBreathe) OR (_ePhase = E_DL_MdfPressCyclePhase.eHold)
                OR (_ePhase = E_DL_MdfPressCyclePhase.eDecompress) OR (_ePhase = E_DL_MdfPressCyclePhase.eUnload);
_bStateChanged := (_ePhase <> _ePhasePrev);                                      (* 相位变化沿判据 / Phase change flag *)
_bTmrRun := _bActiveStep AND bSafetyOk AND bEnable AND (NOT _bFault) AND (NOT _bStateChanged);
_bHoldRun := (_ePhase = E_DL_MdfPressCyclePhase.eHold) AND bSafetyOk AND bEnable AND (NOT _bFault)
             AND (NOT _bStateChanged) AND bCloseLimit;
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
tonStep(IN := _bTmrRun, PT := tStepTimeout);                                     (* 步超时窗无条件刷新 / Step window *)
tonHold(IN := _bHoldRun, PT := tHoldTime);                                       (* 保压窗无条件刷新 / Hold window *)

(* 段 1：单拍指令与压力预置（R256） *)
bLoadCmd := FALSE;                                                               (* 装板指令预清 / Preset load *)
bCloseCmd := FALSE;                                                              (* 闭合指令预清 / Preset close *)
bBreatheCmd := FALSE;                                                            (* 排气指令预清 / Preset breathe *)
bUnloadCmd := FALSE;                                                             (* 出板指令预清 / Preset unload *)
bRetreated := FALSE;                                                             (* 退让指示预清 / Preset retreated *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)
_fPress := 0.0;                                                                  (* 压力候选预清 [MPa] / Clear pressure candidate *)

(* 段 2：复位沿处理（作用域：清超温锁存 + 清故障 + 撤销指令 + 迁 eIdle） *)
IF rtReset.Q THEN
    _bOverTemp := FALSE;                                                         (* 清超温锁存 / Clear over-temp latch *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_MdfPressCycleCause.eNone;                                    (* 清成因 / Clear cause *)
    _ePhase := E_DL_MdfPressCyclePhase.eIdle;                                    (* 迁空闲相 / Back to idle *)
END_IF

(* 段 3：组态/非有限故障锁存 *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_MdfPressCycleCause.eCfgIllegal;                          (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_MdfPressCycleCause.eNonFinite;                           (* 归因：非有限 / Non-finite *)
    END_IF
    _ePhase := E_DL_MdfPressCyclePhase.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：垫板超温联锁 —— 任活动步超温即当拍退让（安全方向立即终止，R146） *)
IF _bFin AND (fPlatenTemp > fPlatenTempMax) AND (_bActiveStep OR (_ePhase = E_DL_MdfPressCyclePhase.eRetreat)) THEN
    _bOverTemp := TRUE;                                                          (* 置超温锁存 / Set over-temp latch *)
    IF _bActiveStep THEN
        _eCause := E_DL_MdfPressCycleCause.ePlatenOverTemp;                      (* 归因：垫板超温 / Platen over-temp *)
        _ePhase := E_DL_MdfPressCyclePhase.eRetreat;                             (* 迁中途退让相 / To retreat *)
    END_IF
END_IF

(* 段 5：合模不到位联锁（闭合相内看门狗到且限位未到，判不到位并锁存） *)
IF tonStep.Q AND (_ePhase = E_DL_MdfPressCyclePhase.eClose) AND (NOT bCloseLimit) AND (NOT _bFault) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_MdfPressCycleCause.eCloseIncomplete;                         (* 归因：合模不到位 / Closing incomplete *)
    _ePhase := E_DL_MdfPressCyclePhase.eFault;                                   (* 迁故障相（不再写 eRetreat，避免双重迁相） / To fault *)
END_IF

(* 段 6：其他步超时锁存（闭合相已在段 5 单独归因，此处排除） *)
IF tonStep.Q AND _bActiveStep AND (NOT _bFault) AND (_ePhase <> E_DL_MdfPressCyclePhase.eClose) THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_MdfPressCycleCause.eTimeout;                                 (* 归因：步超时 / Timeout *)
    _ePhase := E_DL_MdfPressCyclePhase.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 7：主顺控状态机（ELSE 兜底迁 eFault，红线 R6） *)
CASE _ePhase OF
    E_DL_MdfPressCyclePhase.eIdle:                                               (* 空闲：压力卸除，等启动 / Idle *)
        _fPress := 0.0;                                                          (* 压力归零 [MPa] / Zero pressure *)
        IF bEnable AND bStart AND bSafetyOk AND (NOT _bFault) AND (NOT _bOverTemp) THEN
            _ePhase := E_DL_MdfPressCyclePhase.eLoad;                            (* 迁装板相（带全量闸位复检 R274） / To load *)
        END_IF
    E_DL_MdfPressCyclePhase.eLoad:                                               (* 装板：垫板进机 *)
        bLoadCmd := TRUE;                                                        (* 输出装板指令 / Load command *)
        _fPress := 0.0;                                                          (* 装板期无压 [MPa] / No pressure *)
        IF bBoardLoaded THEN
            _ePhase := E_DL_MdfPressCyclePhase.eClose;                           (* 到位即闭合 / To close *)
        END_IF
    E_DL_MdfPressCyclePhase.eClose:                                              (* 闭合：快闭至合模限位 *)
        bCloseCmd := TRUE;                                                       (* 输出闭合指令 / Close command *)
        _fPress := fPressMin;                                                    (* 闭合期最低压 [MPa] / Minimum pressure *)
        IF bCloseLimit THEN
            _ePhase := E_DL_MdfPressCyclePhase.eBreathe;                         (* 合模到位即排气 / To breathe *)
        END_IF
    E_DL_MdfPressCyclePhase.eBreathe:                                            (* 排气：闭合后排汽 *)
        bBreatheCmd := TRUE;                                                     (* 输出排气指令 / Breathe command *)
        _fPress := fPressSp * 0.5;                                               (* 排气期半压 [MPa] / Half pressure *)
        IF bBreatheDone THEN
            _ePhase := E_DL_MdfPressCyclePhase.eHold;                            (* 排气完成即保压 / To hold *)
        END_IF
    E_DL_MdfPressCyclePhase.eHold:                                               (* 保压：至保压窗满足 *)
        _fPress := fPressSp;                                                     (* 保压压力 [MPa] / Holding pressure *)
        IF bCloseLimit AND tonHold.Q THEN
            _ePhase := E_DL_MdfPressCyclePhase.eDecompress;                      (* 保压满足即卸压 / To decompress *)
        END_IF
    E_DL_MdfPressCyclePhase.eDecompress:                                         (* 卸压：分级卸至常压 *)
        _fPress := fPressSp * 0.2;                                               (* 卸压期残压 [MPa] / Residual pressure *)
        IF tonStep.ET >= (tStepTimeout / 2) THEN
            _fPress := 0.0;                                                      (* 后半程卸至常压 [MPa] / Zero pressure *)
            _ePhase := E_DL_MdfPressCyclePhase.eUnload;                          (* 迁出板相 / To unload *)
        END_IF
    E_DL_MdfPressCyclePhase.eUnload:                                             (* 出板：垫板出机 *)
        bUnloadCmd := TRUE;                                                      (* 输出出板指令 / Unload command *)
        _fPress := 0.0;                                                          (* 出板期无压 [MPa] / No pressure *)
        IF bUnloadDone THEN
            _ePhase := E_DL_MdfPressCyclePhase.eDone;                            (* 出机即完成 / To done *)
        END_IF
    E_DL_MdfPressCyclePhase.eDone:                                               (* 完成：等 bStart 撤销 *)
        _fPress := 0.0;                                                          (* 完成相无压 [MPa] / Zero pressure *)
        IF NOT bStart THEN
            _ePhase := E_DL_MdfPressCyclePhase.eIdle;                            (* 回空闲 / Back to idle *)
        END_IF
    E_DL_MdfPressCyclePhase.eRetreat:                                            (* 中途退让：保守压力，等复位或撤使能 *)
        _fPress := fPressMin;                                                    (* 退让压力取下限 [MPa] / Retreat pressure *)
        IF (NOT bEnable) OR ((NOT _bOverTemp) AND rtReset.Q) THEN
            _ePhase := E_DL_MdfPressCyclePhase.eIdle;                            (* 撤使能或复位后退回空闲（R152） / Back to idle *)
        END_IF
    E_DL_MdfPressCyclePhase.eFault:                                              (* 故障相：锁存回放 / Fault *)
        _fPress := 0.0;                                                          (* 故障相卸压 [MPa] / Zero pressure *)
        ;                                                                        (* 仅复位沿清除 / Cleared by reset only *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _ePhase := E_DL_MdfPressCyclePhase.eFault;                               (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_MdfPressCycleCause.ePhaseBad;                            (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 8：压力候选三集合非有限复检（R19） *)
IF (_fPress <> _fPress) OR ((_fPress - _fPress) <> (_fPress - _fPress)) THEN
    _bFault := TRUE;                                                             (* 压力候选非有限 / Non-finite pressure *)
    _eCause := E_DL_MdfPressCycleCause.eNonFinite;                               (* 归因 / Cause *)
    _fPress := 0.0;                                                              (* 候选拒收写安全零点 / Reject to zero *)
END_IF
IF (NOT _bFault) AND ((_fPress < fPressMin) OR (_fPress > fPressMax)) THEN
    _bFault := TRUE;                                                             (* 压力越量程 / Pressure out of range *)
    _eCause := E_DL_MdfPressCycleCause.eNonFinite;                               (* 归因：越界 / Out of range *)
    _fPress := 0.0;                                                              (* 候选拒收写安全零点 / Reject to zero *)
END_IF

(* 段 9：统一出口闸（唯一裁决点；故障/退让/急停时全部动作撤销、压力降 0，R19/R22） *)
IF _bFault OR (NOT bSafetyOk) OR (NOT bEnable) THEN
    bLoadCmd := FALSE;                                                           (* 安全侧：撤销装板 / Safe revoke *)
    bCloseCmd := FALSE;                                                          (* 安全侧：撤销闭合 / Safe revoke *)
    bBreatheCmd := FALSE;                                                        (* 安全侧：撤销排气 / Safe revoke *)
    bUnloadCmd := FALSE;                                                         (* 安全侧：撤销出板 / Safe revoke *)
    fPressCmd := 0.0;                                                            (* 安全侧：压力降 0 字面量 [MPa] / Safe zero pressure *)
    bDone := FALSE;                                                              (* 完成位撤销 / Done cleared *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    fPressCmd := _fPress;                                                        (* 压力指令 [MPa] / Pressure command *)
    bDone := (_ePhase = E_DL_MdfPressCyclePhase.eDone);                          (* 完成位由相位派生 / Done from phase *)
    bRetreated := (_ePhase = E_DL_MdfPressCyclePhase.eRetreat);                  (* 退让位由相位派生 / Retreated from phase *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF
bOverTemp := _bOverTemp;                                                         (* 超温锁存出口 [-] / Over-temp latch outlet *)

(* 段 10：步号映射（相位枚举到数值步号，单一映射点） *)
CASE _ePhase OF
    E_DL_MdfPressCyclePhase.eLoad:       udiStep := 1;                           (* 步 1 装板 / Step 1 *)
    E_DL_MdfPressCyclePhase.eClose:      udiStep := 2;                           (* 步 2 闭合 / Step 2 *)
    E_DL_MdfPressCyclePhase.eBreathe:    udiStep := 3;                           (* 步 3 排气 / Step 3 *)
    E_DL_MdfPressCyclePhase.eHold:       udiStep := 4;                           (* 步 4 保压 / Step 4 *)
    E_DL_MdfPressCyclePhase.eDecompress: udiStep := 5;                           (* 步 5 卸压 / Step 5 *)
    E_DL_MdfPressCyclePhase.eUnload:     udiStep := 6;                           (* 步 6 出板 / Step 6 *)
    E_DL_MdfPressCyclePhase.eDone:       udiStep := 7;                           (* 步 7 完成 / Step 7 *)
ELSE
    udiStep := 0;                                                                (* 其余相位步号 0 / Other phases step 0 *)
END_CASE

(* 段 11：相位快照推进（供下拍步窗复位判据） *)
_ePhasePrev := _ePhase;

(* 段 12：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_ePhase <> E_DL_MdfPressCyclePhase.eFault) THEN
    _ePhase := E_DL_MdfPressCyclePhase.eFault;                                   (* 补迁故障相 / Force fault *)
END_IF

(* 段 13：出口映射（R191） *)
ePhase := _ePhase;                                                               (* 相位出口 / Phase outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
