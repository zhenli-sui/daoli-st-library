(*
  FB_DL_MdfCoolingStarWheelCtrl — 冷却翻板星轮节拍单状态机，含堵板检测与计数
  分类：DL_Device | 复杂度：C2 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：节拍 12 s/板，翻板动作超时 3 s，星轮工位 12 个
                → 每 12 s 触发一次 eIndex，翻板到位 bIndexDone 在 3 s 内置位 → 计数 +1
                → 若 eIndex 驻留 3 s 未到位 → 判堵板，锁存 bJamLatched 并迁 eFault
                → 12 工位满板即一轮 = 144 s（12*12）
  节拍窗自复位说明（R188）：tonCycle 的 IN 由自身输出取反驱动（IN := NOT tonCycle.Q），
                            构成自复位周期窗，不依赖外部沿清零；tonIndex 为反相看门狗窗
  输出语义声明（R191）：bEnable=FALSE 或堵板锁存时 bIndexCmd=FALSE（星轮停，安全侧）
*)
TYPE E_DL_StarWheelState :
(
    eIdle   := 0,                            (* 未使能：星轮停、计数保持 / Disabled *)
    eWait   := 10,                           (* 等节拍：周期窗计时 / Waiting for cycle *)
    eIndex  := 20,                           (* 翻板进给：等到位反馈 / Indexing *)
    eFault  := 90                            (* 故障锁存相（堵板/组态非法） / Fault latched *)
);
END_TYPE

TYPE E_DL_StarWheelCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：时间/工位数越域 / Illegal configuration *)
    eJam       := 2,                         (* 堵板（翻板超时未到位） / Board jam *)
    ePhaseBad  := 3                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_MdfCoolingStarWheelCtrl
VAR_INPUT
    bEnable      : BOOL := TRUE;             (* 使能 [-] / Enable *)
    bReset       : BOOL := FALSE;            (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
    bBoardPresent : BOOL := FALSE;           (* 待翻板在位反馈 [-] / Board present *)
    bIndexDone   : BOOL := FALSE;            (* 翻板到位反馈 [-] / Index complete feedback *)
    tCycle       : TIME := T#12S;            (* 节拍周期，域 > 0 [s] / Cycle period *)
    tIndexTimeout : TIME := T#3S;            (* 翻板超时（堵板判据），域 > 0 [s] / Index timeout *)
    nStation     : INT := 12;                (* 星轮工位数 1..40 [-] / Station count *)
END_VAR
VAR_OUTPUT
    bIndexCmd    : BOOL;                     (* 翻板进给指令 [-] / Index command *)
    bJamLatched  : BOOL;                     (* 堵板锁存（复位沿或撤使能清除）[-] / Jam latch *)
    udiBoardCnt  : UDINT;                    (* 累计翻板数（撤使能清零）[块] / Board counter *)
    udiStation   : UDINT;                    (* 当前工位号 1..n [-] / Current station *)
    eState       : E_DL_StarWheelState;      (* 状态出口 [-] / State outlet *)
    eCause       : E_DL_StarWheelCause;      (* 故障成因出口 [-] / Fault cause outlet *)
    bError       : BOOL;                     (* 故障锁存标志 [-] / Fault latch flag *)
    bValid       : BOOL;                     (* 出口有效 [-] / Valid *)
END_VAR
VAR
    _eState   : E_DL_StarWheelState := E_DL_StarWheelState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause   : E_DL_StarWheelCause := E_DL_StarWheelCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault   : BOOL;                        (* 故障锁存位 / Latched fault *)
    _bJam     : BOOL;                        (* 堵板锁存量 / Jam latch internal *)
    _bCfgBad  : BOOL;                        (* 组态非法当拍量 / Illegal config this scan *)
    rtReset   : R_TRIG;                      (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    tonCycle  : TON;                         (* 节拍周期窗（自复位），段 0 无条件刷新 / Cycle window *)
    tonIndex  : TON;                         (* 翻板看门狗窗，段 0 无条件刷新 / Index watchdog *)
    _udiBoards : UDINT;                      (* 翻板计数内部量 [块] / Board counter internal *)
    _udiStation : UDINT;                     (* 工位号内部量 [-] / Station internal *)
    _bIndexCmd : BOOL;                       (* 翻板指令内部量 / Index command internal *)
END_VAR
VAR CONSTANT
    MSW_STATION_MAX : INT := 40;             (* 工位数可置信上限 [-] / Station ceiling *)
    MSW_CNT_MAX : UDINT := 4000000000;       (* 计数饱和上限（防回绕）[块] / Counter saturation *)
END_VAR

(* 段 0：当拍判据派生 + 定时器/边沿实例无条件刷新（R7 / R188 自复位周期窗） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bCfgBad := (tCycle <= T#0MS) OR (tIndexTimeout <= T#0MS)                        (* 两个时间窗须为正 / Positive windows *)
            OR (nStation < 1) OR (nStation > MSW_STATION_MAX);                   (* 工位数区间 / Station range *)
tonCycle(IN := NOT tonCycle.Q, PT := tCycle);                                    (* 节拍周期窗自复位（IN 由自身 Q 取反驱动） / Self-reset cycle window *)
tonIndex(IN := (_eState = E_DL_StarWheelState.eIndex) AND bEnable AND (NOT _bFault), PT := tIndexTimeout);  (* 翻板看门狗窗无条件刷新 / Index watchdog *)

(* 段 1：单拍量预清零（R107：堵板锁存与计数属保持量，不入本段） *)
bValid := FALSE;                                                                 (* 有效性预清 / Preset validity *)

(* 段 2：复位沿处理（作用域：清堵板锁存 + 清计数 + 清故障 + 迁 eIdle，R311 逐项声明） *)
IF rtReset.Q THEN
    _bJam := FALSE;                                                              (* 清堵板锁存 / Clear jam latch *)
    _udiBoards := 0;                                                             (* 清翻板计数 / Clear board counter *)
    _udiStation := 1;                                                            (* 工位号回 1 / Station back to 1 *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_StarWheelCause.eNone;                                        (* 清成因 / Clear cause *)
    _eState := E_DL_StarWheelState.eIdle;                                        (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：组态故障锁存（本件无浮点入参，仅时间与工位数域闸） *)
IF _bCfgBad AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_StarWheelCause.eCfgIllegal;                                  (* 归因：组态非法 / Bad config *)
    _eState := E_DL_StarWheelState.eFault;                                       (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：堵板锁存（翻板相驻留超看门狗窗仍未到位） *)
IF tonIndex.Q AND (_eState = E_DL_StarWheelState.eIndex) AND (NOT _bFault) THEN
    _bJam := TRUE;                                                               (* 置堵板锁存 / Set jam latch *)
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    _eCause := E_DL_StarWheelCause.eJam;                                         (* 归因：堵板 / Jam *)
    _eState := E_DL_StarWheelState.eFault;                                       (* 同步迁故障相 / To fault *)
END_IF

(* 段 5：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_StarWheelState.eIdle:                                                   (* 未使能：星轮停、锁存清零（R20） *)
        _bIndexCmd := FALSE;                                                     (* 翻板指令撤销 / Index revoked *)
        _bJam := FALSE;                                                          (* 撤使能清堵板锁存 / Clear jam on disable *)
        _udiBoards := 0;                                                         (* 撤使能清计数 / Clear counter on disable *)
        _udiStation := 1;                                                        (* 工位号回 1 / Station back to 1 *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_StarWheelState.eWait;                                (* 进入等节拍（带闸位复检） / Enter wait *)
        END_IF
    E_DL_StarWheelState.eWait:                                                   (* 等节拍：周期窗到或有板即翻 *)
        _bIndexCmd := FALSE;                                                     (* 翻板指令撤销 / Index revoked *)
        IF NOT bEnable THEN
            _eState := E_DL_StarWheelState.eIdle;                                (* 撤使能回空闲 / Back to idle *)
        ELSIF bBoardPresent AND (tonCycle.Q OR bIndexDone) THEN
            _eState := E_DL_StarWheelState.eIndex;                               (* 节拍到且有板即翻板 / To index *)
        END_IF
    E_DL_StarWheelState.eIndex:                                                  (* 翻板进给：等到位反馈 *)
        _bIndexCmd := TRUE;                                                      (* 输出翻板指令 / Index command *)
        IF NOT bEnable THEN
            _eState := E_DL_StarWheelState.eIdle;                                (* 撤使能回空闲 / Back to idle *)
        ELSIF bIndexDone THEN
            IF _udiBoards < MSW_CNT_MAX THEN
                _udiBoards := _udiBoards + 1;                                    (* 累计翻板数（饱和防回绕） / Saturating count *)
            END_IF
            IF _udiStation < INT_TO_UDINT(nStation) THEN
                _udiStation := _udiStation + 1;                                  (* 工位号递增 / Station increment *)
            ELSE
                _udiStation := 1;                                                (* 满一轮回 1 号工位 / Wrap to station 1 *)
            END_IF
            _eState := E_DL_StarWheelState.eWait;                                (* 到位即回等节拍 / Back to wait *)
        END_IF
    E_DL_StarWheelState.eFault:                                                  (* 故障相：锁存回放，仅复位沿或撤使能出 *)
        _bIndexCmd := FALSE;                                                     (* 故障相翻板指令撤销 / Index revoked *)
        IF NOT bEnable THEN
            _eState := E_DL_StarWheelState.eIdle;                                (* 撤使能可解除（R152 可达路径） / Released by disable *)
        END_IF
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_StarWheelState.eFault;                                   (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_StarWheelCause.ePhaseBad;                                (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 6：统一出口闸（唯一裁决点；故障/堵板/未使能时星轮停，R19/R22） *)
IF _bFault OR _bJam OR (NOT bEnable) THEN
    bIndexCmd := FALSE;                                                          (* 安全侧：星轮停 / Safe stop *)
    bValid := FALSE;                                                             (* 无效 / Invalid *)
ELSE
    bIndexCmd := _bIndexCmd;                                                     (* 翻板指令 [-] / Index command *)
    bValid := TRUE;                                                              (* 有效 / Valid *)
END_IF
bJamLatched := _bJam;                                                            (* 堵板锁存出口 [-] / Jam latch outlet *)
udiBoardCnt := _udiBoards;                                                       (* 翻板计数出口 [块] / Board counter outlet *)
udiStation := _udiStation;                                                       (* 工位号出口 [-] / Station outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_StarWheelState.eFault) THEN
    _eState := E_DL_StarWheelState.eFault;                                       (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
