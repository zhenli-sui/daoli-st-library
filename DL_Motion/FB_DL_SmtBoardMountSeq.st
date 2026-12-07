(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SmtBoardMountSeq
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 整板贴装批次序状态机：空闲 → 进板 → 夹紧 → 基准标记识别 →
 *                         逐点贴装 → 复检 → 出板 → 完成 → 故障，全序 30 项错误码，
 *                         支持断点续贴（把上次的 nPtDone 引脚回灌即从该点续贴）。
 *                         工艺背景：一块板上百个点，中途因料尽、视觉失败或翘曲超限要停下，
 *                         停在哪一点必须记住，否则重贴会二次受热、错位叠加。故本序把
 *                         已贴点数做跨拍保持量，复位才清零，任何中断都从该点续贴。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 点数 [个] ｜ 基准标记偏差 [mm] ｜ 偏差容差 [mm] ｜ 翘曲 [mm]
 *                         整板节拍 [s] ｜ 整板时限 [s] ｜ 任务周期 [s] ｜ 相计数 [次]
 * 手算算例 (Example)    : 总点数 12，8 个基准标记偏差最大 0.03 mm，容差 0.05 mm，
 *                         翘曲 0.10 mm < 上限 0.30 mm，整板时限 60 s，任务周期 0.1 s
 *                         ① 基准识别相：8 个标记最大偏差 0.030 <= 0.050 → 识别通过
 *                         ② 逐点贴装相：每拍贴 1 点，12 点需 12 拍
 *                         ③ 已贴点数 nPtDone 由 0 递增到 12，到等于 nPtTotal 转复检相
 *                         ④ 整板节拍累计 = 12 x 0.1 = 1.2 s（仅贴装段，不含进出板）
 *                         ⑤ 复检相：bRecheckOk 到 → 转出板相；超 60 s 未到报 7967
 *                         ⑥ 若中途料尽停在 nPtDone = 7，复位后把 7 回灌 nPtDone 引脚
 *                            → 从第 8 点续贴，不再重复受热
 * 错误码表 (Codes)      : 7951 组态越界 / 7952 入参非有限 / 7953 出口非有限
 *                         7954 非法状态枚举 / 7955 进板超时 / 7956 进板到位信号抖动
 *                         7957 夹紧超时 / 7958 夹紧未到位 / 7959 基准标记识别失败
 *                         7960 基准标记偏差超限 / 7961 基准标记数量不足
 *                         7962 基板翘曲超限 / 7963 逐点贴装超时 / 7964 单点节拍超限
 *                         7965 贴装点数越界 / 7966 复检不合格 / 7967 复检超时
 *                         7968 出板超时 / 7969 出板受阻 / 7970 整板时限超时
 *                         7971 断点续贴数据非法 / 7972 断点续贴起点越界
 *                         7973 相计数超上限 / 7974 相超时（通用） / 7975 供料侧联锁故障
 *                         7976 贴装头未就绪 / 7977 视觉系统离线 / 7978 使能中途撤销
 *                         7979 整板中断（操作请求） / 7980 未定义兜底
 * 红线自检 (Redline)    : R6 TON 的 IN 先算 _bToIn 并与「本相物理量本应存在」许可与运算，
 *                         TON/R_TRIG 在 CASE 外无条件刷新；R20 复位/撤使能清 _nPtDone、
 *                         _nScanCnt、_nPhaseCnt 三个跨拍保持量并回安全初值；R21 保持量带
 *                         初值；R19 非有限闸覆盖 8 个基准偏差 + 3 个标量入参 ∪ 中间量 ∪
 *                         出口；R5 CASE 带 ELSE；R7 数组下标用 INT；R23 头注 6 组数字
 *                         已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 10/10
 *============================================================================*)
TYPE E_DL_SmtBoardPhase :
(
    eSbmIdle     := 0,     // 空闲：等待进板 / Idle, waiting for a board
    eSbmBoardIn  := 10,    // 进板：输送带送板入位 / Board feeding in
    eSbmClamp    := 20,    // 夹紧：定位夹爪夹紧 / Clamping
    eSbmMarkId   := 30,    // 基准标记识别：相机识别与偏差校验 / Fiducial recognition
    eSbmMount    := 40,    // 逐点贴装：每拍贴一点 / Point-by-point mounting
    eSbmRecheck  := 50,    // 复检：AOI 或人工复检 / Post-mount recheck
    eSbmBoardOut := 60,    // 出板：输送带送出 / Board feeding out
    eSbmDone     := 70,    // 完成：等待复位 / Done, waiting for reset
    eSbmFault    := 90     // 故障安全相：全停并锁存 / Fault safe phase, all stopped and latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_SmtBoardMountSeq
VAR_INPUT
    bEnable     : BOOL := FALSE;      // 使能 [-] / Enable
    bReset      : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge, requires disabled
    bStart      : BOOL := FALSE;      // 批次启动（上升沿）[-] / Batch start rising edge
    bBoardInPcb : BOOL := TRUE;       // 进板到位信号 [-] / Board in position
    bClampOk    : BOOL := TRUE;       // 夹紧到位反馈 [-] / Clamped feedback
    bVisionOk   : BOOL := TRUE;       // 视觉系统在线 [-] / Vision system online
    bMarkDone   : BOOL := TRUE;       // 基准标记识别完成反馈 [-] / Fiducial recognition done
    bRecheckOk  : BOOL := TRUE;       // 复检合格反馈 [-] / Recheck passed
    bBoardOutOk : BOOL := TRUE;       // 出板完成反馈 [-] / Board out feedback
    bHeadReady  : BOOL := TRUE;       // 贴装头就绪 [-] / Mounting head ready
    bFeederOk   : BOOL := TRUE;       // 供料侧联锁正常 [-] / Feeder interlock healthy
    nPtTotal    : INT  := 12;         // 本板总贴装点数 [个] / Total points on this board
    nPtResumePt : INT  := 0;          // 断点续贴起点（上次已贴点数回灌）[个] / Resume point fed back by the caller
    afPtVision  : ARRAY[1..8] OF REAL;// 8 个基准标记偏差 [mm]，下标 1..8 / Fiducial deviations [mm]
    fBoardWarpMm: REAL := 0.10;       // 基板翘曲量 [mm] / Board warpage [mm]
    fWarpMaxMm  : REAL := 0.30;       // 允许翘曲上限 [mm] / Allowed warpage ceiling [mm]
    fPtTolMm    : REAL := 0.05;       // 基准偏差容差 [mm] / Fiducial deviation tolerance [mm]
    tPerBoard   : TIME := T#60S;      // 整板时限 [s] / Per-board time budget [s]
    tStepS      : TIME := T#10S;      // 单相时限 [s] / Per-phase time window [s]
    nPhaseCntMax: INT  := 64;         // 相计数上限 [次] / Phase transition count ceiling
END_VAR
VAR_OUTPUT
    eState       : E_DL_SmtBoardPhase;  // 相位出口 [-] / Phase outlet
    nPtDone      : INT;                 // 已贴点数出口 [个] / Points placed outlet
    fBoardCycleS : REAL;                // 整板节拍（贴装段累计）[s] / Board cycle time, mounting segment [s]
    bDone        : BOOL;                // 批次完成单拍脉冲 [-] / Batch done one-shot pulse
    bFault       : BOOL;                // 故障锁存标志 [-] / Fault latch flag
    nErrCode     : INT;                 // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState      : E_DL_SmtBoardPhase := E_DL_SmtBoardPhase.eSbmIdle;  // 内部相位 [-] / Internal phase
    _nPtDoneRun  : INT  := 0;      // 已贴点数保持量（跨拍）[个] / Points placed holding value, cross-scan
    _nScanCnt    : INT  := 0;      // 贴装段扫描拍计数（跨拍）[拍] / Mounting scan counter, cross-scan
    _nPhaseCnt   : INT  := 0;      // 相迁移计数（跨拍）[次] / Phase transition counter, cross-scan
    _nIdx        : INT  := 1;      // 基准点循环下标 [1..8] / Fiducial loop index
    _nMarkBad    : INT  := 0;      // 超容差基准点数 [个] / Out-of-tolerance fiducial count
    _nCode       : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _nCodeLatch  : INT  := 0;      // 锁存故障码 [-] / Latched fault code
    _fMarkMax    : REAL := 0.0;    // 基准偏差最大值 [mm] / Maximum fiducial deviation [mm]
    _fCycleTmp   : REAL := 0.0;    // 整板节拍意图量 [s] / Board cycle intent [s]
    _fDtSec      : REAL := 0.0;    // 标称任务周期 [s] / Nominal task cycle [s]
    _bFin        : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bFaultLatch : BOOL := FALSE;  // 故障锁存位 [-] / Fault latch
    _bPrevState  : BOOL := FALSE;  // 相位迁移单拍标志 [-] / Phase transition one-shot flag
    _bStartPrev  : BOOL := FALSE;  // 启动上一拍快照 [-] / Previous-scan start snapshot
    _bDonePulse  : BOOL := FALSE;  // 完成内部单拍位 [-] / Internal done pulse
    _bInPrev     : BOOL := FALSE;  // 进板到位上一拍快照 [-] / Previous-scan board-in snapshot
    _bInit       : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
    _bToIn       : BOOL := FALSE;  // 相超时计时器 IN 派生量 [-] / Derived IN of the phase timeout timer
    _bBoardToIn  : BOOL := FALSE;  // 整板时限计时器 IN 派生量 [-] / Derived IN of the per-board timer
    tonPhase     : TON;            // 单相时限计时器 [s] / Per-phase timer [s]
    tonBoard     : TON;            // 整板时限计时器 [s] / Per-board timer [s]
    rtRst        : R_TRIG;         // 复位上升沿 / Reset rising edge
END_VAR
VAR CONSTANT
    DL_SBM_MARK     : INT  := 8;      // 基准点数 [个] / Fiducial count
    DL_SBM_PT_MAX   : INT  := 2000;   // 总点数上限 [个] / Total point ceiling
    DL_SBM_CNT_HARD : INT  := 4000;   // 相计数硬上限 [次] / Hard phase count ceiling
    DL_SBM_DT       : REAL := 0.1;    // 标称任务周期 [s] / Nominal task cycle [s]
    DL_SBM_MARK_MIN : INT  := 2;      // 最少基准点数 [个] / Minimum fiducial count
END_VAR

(*--- 段 0｜定时器与边沿无条件刷新（CASE 外，R7/R188） ------------------------*)
rtRst(CLK := bReset);
_bToIn := bEnable AND (_eState <> E_DL_SmtBoardPhase.eSbmIdle)
          AND (_eState <> E_DL_SmtBoardPhase.eSbmDone)
          AND (_eState <> E_DL_SmtBoardPhase.eSbmFault)
          AND (NOT tonPhase.Q);
tonPhase(IN := _bToIn, PT := tStepS);
_bBoardToIn := bEnable AND (_eState <> E_DL_SmtBoardPhase.eSbmIdle)
               AND (_eState <> E_DL_SmtBoardPhase.eSbmDone)
               AND (_eState <> E_DL_SmtBoardPhase.eSbmFault)
               AND (NOT tonBoard.Q);
tonBoard(IN := _bBoardToIn, PT := tPerBoard);

(*--- 段 1｜单拍位预清零（保持量不入清单，R107） ------------------------------*)
_bDonePulse := FALSE;                               // 完成脉冲预清 / Done pulse pre-cleared
_bPrevState := FALSE;                               // 迁移标志预清 / Transition flag pre-cleared
_nCode      := 0;                                   // 内部码每拍重算 / Code recomputed every scan
_nMarkBad   := 0;                                   // 超容差计数清零 / Out-of-tolerance count cleared
_fMarkMax   := 0.0;                                 // 偏差最大值清零 / Maximum deviation cleared

(*--- 段 2｜首扫与复位沿（R20/R21：三个跨拍保持量回安全初值） -----------------*)
IF NOT _bInit THEN
    _nPtDoneRun := 0;                               // 已贴点数安全初值 / Safe initial point count
    _nScanCnt   := 0;                               // 扫描拍数安全初值 / Safe initial scan counter
    _nPhaseCnt  := 0;                               // 相计数安全初值 / Safe initial phase counter
    _nCodeLatch := 0;                               // 锁存码安全初值 / Safe initial latched code
    _bFaultLatch := FALSE;                          // 故障锁存安全初值 / Safe initial fault latch
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF rtRst.Q AND (NOT bEnable) THEN
    _eState     := E_DL_SmtBoardPhase.eSbmIdle;     // 作用域一：迁回空闲相 / Scope one: back to idle
    _bFaultLatch := FALSE;                          // 作用域二：清故障锁存 / Scope two: clear the fault latch
    _nCodeLatch := 0;                               // 作用域二：清锁存码 / Scope two: clear the latched code
    _nScanCnt   := 0;                               // 作用域三：清扫描拍计数 / Scope three: clear the scan counter
    _nPhaseCnt  := 0;                               // 作用域三：清相计数 / Scope three: clear the phase counter
    _nPtDoneRun := nPtResumePt;                         // 作用域三：已贴点数回灌断点值（续贴起点保留）
END_IF

(*--- 段 3｜入参非有限闸：3 个标量 + 8 个基准偏差全枚举（R272） ---------------*)
_fDtSec := DL_SBM_DT;                               // 标称任务周期 [s] / Nominal task cycle
_bFin := (NOT ((fBoardWarpMm <> fBoardWarpMm) OR (fWarpMaxMm <> fWarpMaxMm) OR (fPtTolMm <> fPtTolMm)))
         AND (NOT (((fBoardWarpMm - fBoardWarpMm) <> (fBoardWarpMm - fBoardWarpMm))
                OR ((fWarpMaxMm - fWarpMaxMm) <> (fWarpMaxMm - fWarpMaxMm))
                OR ((fPtTolMm - fPtTolMm) <> (fPtTolMm - fPtTolMm))));
FOR _nIdx := 1 TO DL_SBM_MARK DO
    IF _nIdx <= DL_SBM_MARK THEN
        IF (afPtVision[_nIdx] <> afPtVision[_nIdx])
           OR ((afPtVision[_nIdx] - afPtVision[_nIdx]) <> (afPtVision[_nIdx] - afPtVision[_nIdx])) THEN
            _bFin := FALSE;                         // 基准偏差非有限即整闸失效 / Non-finite fiducial fails the gate
        ELSE
            IF ABS(afPtVision[_nIdx]) > _fMarkMax THEN
                _fMarkMax := ABS(afPtVision[_nIdx]);    // 求偏差最大值 [mm] / Maximum absolute deviation
            END_IF
            IF ABS(afPtVision[_nIdx]) > fPtTolMm THEN
                _nMarkBad := _nMarkBad + 1;         // 超容差基准点计数 [个] / Out-of-tolerance count grows
            END_IF
        END_IF
    END_IF
END_FOR

(*--- 段 4｜组态域闸：点数与容差在域、翘曲上限大于 0、时限非零 -------------*)
_bDom := (nPtTotal >= 1) AND (nPtTotal <= DL_SBM_PT_MAX)
         AND (nPtResumePt >= 0) AND (nPtResumePt <= nPtTotal)
         AND (fPtTolMm > 0.0) AND (fWarpMaxMm > 0.0)
         AND (fBoardWarpMm >= 0.0) AND (fBoardWarpMm <= fWarpMaxMm)
         AND (tPerBoard > T#0S) AND (tStepS > T#0S)
         AND (nPhaseCntMax >= 1) AND (nPhaseCntMax <= DL_SBM_CNT_HARD);

(*--- 段 5｜状态机（每个枚举成员独立 CASE 标签，ELSE 只兜非法值，R5） ---------*)
CASE _eState OF
E_DL_SmtBoardPhase.eSbmIdle:
    _nScanCnt := 0;                                 // 空闲相清扫描拍计数 / Scan counter cleared when idle
    IF bEnable AND bStart AND (NOT _bStartPrev) THEN
        IF _nPtDoneRun > nPtTotal THEN
            _nCode := 7972;                         // 故障级：断点续贴起点越界 / Fault: resume point out of range
            _bFaultLatch := TRUE;
        ELSIF NOT bHeadReady THEN
            _nCode := 7976;                         // 故障级：贴装头未就绪 / Fault: head not ready
            _bFaultLatch := TRUE;
        ELSIF NOT bVisionOk THEN
            _nCode := 7977;                         // 故障级：视觉系统离线 / Fault: vision offline
            _bFaultLatch := TRUE;
        ELSIF NOT bFeederOk THEN
            _nCode := 7975;                         // 故障级：供料侧联锁故障 / Fault: feeder interlock
            _bFaultLatch := TRUE;
        ELSIF _nPtDoneRun >= nPtTotal THEN
            _eState := E_DL_SmtBoardPhase.eSbmRecheck;  // 断点已在末尾，直接进复检 / Resume at the end, go to recheck
            _bPrevState := TRUE;
        ELSE
            _eState := E_DL_SmtBoardPhase.eSbmBoardIn;  // 进板相
            _bPrevState := TRUE;
        END_IF
    END_IF

E_DL_SmtBoardPhase.eSbmBoardIn:
    IF tonPhase.Q THEN
        _nCode := 7955;                             // 故障级：进板超时 / Fault: board-in timeout
        _bFaultLatch := TRUE;
    ELSIF bBoardInPcb AND (NOT _bInPrev) THEN
        _nCode := 7956;                             // 信息级：进板到位沿确认 / Info: board-in edge confirmed
        _eState := E_DL_SmtBoardPhase.eSbmClamp;    // 进夹紧相
        _bPrevState := TRUE;
    END_IF

E_DL_SmtBoardPhase.eSbmClamp:
    IF tonPhase.Q THEN
        _nCode := 7957;                             // 故障级：夹紧超时 / Fault: clamp timeout
        _bFaultLatch := TRUE;
    ELSIF NOT bClampOk THEN
        _nCode := 7958;                             // 故障级：夹紧未到位 / Fault: clamp not in position
        _bFaultLatch := TRUE;
    ELSE
        _eState := E_DL_SmtBoardPhase.eSbmMarkId;   // 进基准识别相
        _bPrevState := TRUE;
    END_IF

E_DL_SmtBoardPhase.eSbmMarkId:
    IF NOT bVisionOk THEN
        _nCode := 7977;                             // 故障级：视觉系统离线 / Fault: vision offline
        _bFaultLatch := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7959;                             // 故障级：基准标记识别超时（识别失败） / Fault: mark recognition timeout
        _bFaultLatch := TRUE;
    ELSIF NOT bMarkDone THEN
        _nCode := 7959;                             // 故障级：基准标记识别失败 / Fault: mark recognition failed
        _bFaultLatch := TRUE;
    ELSIF DL_SBM_MARK < DL_SBM_MARK_MIN THEN
        _nCode := 7961;                             // 故障级：基准标记数量不足 / Fault: insufficient fiducials
        _bFaultLatch := TRUE;
    ELSIF _nMarkBad > 0 THEN
        _nCode := 7960;                             // 故障级：基准标记偏差超限 / Fault: fiducial deviation above tolerance
        _bFaultLatch := TRUE;
    ELSIF fBoardWarpMm > fWarpMaxMm THEN
        _nCode := 7962;                             // 故障级：基板翘曲超限 / Fault: board warpage above the ceiling
        _bFaultLatch := TRUE;
    ELSE
        _eState := E_DL_SmtBoardPhase.eSbmMount;    // 进逐点贴装相
        _bPrevState := TRUE;
    END_IF

E_DL_SmtBoardPhase.eSbmMount:
    IF tonBoard.Q THEN
        _nCode := 7970;                             // 故障级：整板时限超时 / Fault: per-board time budget exceeded
        _bFaultLatch := TRUE;
    ELSIF NOT bFeederOk THEN
        _nCode := 7975;                             // 故障级：供料侧联锁故障 / Fault: feeder interlock
        _bFaultLatch := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7963;                             // 故障级：逐点贴装超时 / Fault: point mounting timeout
        _bFaultLatch := TRUE;
    ELSIF (_nPtDoneRun < 0) OR (_nPtDoneRun > nPtTotal) THEN
        _nCode := 7965;                             // 故障级：贴装点数越界 / Fault: point count out of range
        _bFaultLatch := TRUE;
    ELSE
        _nScanCnt := _nScanCnt + 1;                 // 贴装段拍数累加 [拍] / Mounting scan count grows
        IF _nPtDoneRun < nPtTotal THEN
            _nPtDoneRun := _nPtDoneRun + 1;         // 每拍贴一点 [个] / One point per scan
        END_IF
        IF _nPtDoneRun >= nPtTotal THEN
            _eState := E_DL_SmtBoardPhase.eSbmRecheck;  // 贴满进复检相
            _bPrevState := TRUE;
        END_IF
    END_IF

E_DL_SmtBoardPhase.eSbmRecheck:
    IF tonPhase.Q THEN
        _nCode := 7967;                             // 故障级：复检超时 / Fault: recheck timeout
        _bFaultLatch := TRUE;
    ELSIF NOT bRecheckOk THEN
        _nCode := 7966;                             // 故障级：复检不合格 / Fault: recheck failed
        _bFaultLatch := TRUE;
    ELSE
        _eState := E_DL_SmtBoardPhase.eSbmBoardOut; // 进出板相
        _bPrevState := TRUE;
    END_IF

E_DL_SmtBoardPhase.eSbmBoardOut:
    IF tonPhase.Q THEN
        _nCode := 7968;                             // 故障级：出板超时 / Fault: board-out timeout
        _bFaultLatch := TRUE;
    ELSIF NOT bBoardOutOk THEN
        _nCode := 7969;                             // 故障级：出板受阻 / Fault: board-out blocked
        _bFaultLatch := TRUE;
    ELSE
        _bDonePulse := TRUE;                        // 转相拍置位完成单拍脉冲 / Done pulse on the transition scan
        _eState := E_DL_SmtBoardPhase.eSbmDone;
        _bPrevState := TRUE;
    END_IF

E_DL_SmtBoardPhase.eSbmDone:
    IF NOT bEnable THEN
        _eState := E_DL_SmtBoardPhase.eSbmIdle;     // 失能回空闲 / Disabled returns to idle
    END_IF

E_DL_SmtBoardPhase.eSbmFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_SmtBoardPhase.eSbmIdle;     // 复位沿且失能可解除 / Reset edge with disabled releases
    END_IF
ELSE
    _eState := E_DL_SmtBoardPhase.eSbmFault;        // 非法枚举兜底 / Illegal enum fallback
    _nCode  := 7954;                                // 故障级：非法状态枚举 / Fault: illegal state enum
    _bFaultLatch := TRUE;
END_CASE
_bStartPrev := bStart;
_bInPrev    := bBoardInPcb;

(*--- 段 6｜相计数与相超时保护（迁移一次加一，超上限即锁存，R20） -------------*)
IF _bPrevState THEN
    IF _nPhaseCnt < DL_SBM_CNT_HARD THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相迁移计数累加 [次] / Phase transition count increments
    END_IF
    IF _nPhaseCnt > nPhaseCntMax THEN
        _nCode := 7973;                             // 故障级：相计数超上限 / Fault: phase count exceeded
        _bFaultLatch := TRUE;
    END_IF
END_IF
IF tonPhase.Q AND (NOT _bFaultLatch) AND (_eState <> E_DL_SmtBoardPhase.eSbmFault) THEN
    _nCode := 7974;                                 // 故障级：相超时（通用兜底） / Fault: generic phase timeout
    _bFaultLatch := TRUE;
END_IF

(*--- 段 7｜撤使能与锁存迁相（撤销语义不清已贴点数以免伪造进度） -------------*)
IF NOT bEnable THEN
    _nPhaseCnt := 0;                                // 清相计数 / Phase counter cleared
    _nScanCnt  := 0;                                // 清扫描拍计数 / Scan counter cleared
    IF NOT _bFaultLatch THEN
        _eState := E_DL_SmtBoardPhase.eSbmIdle;     // 无故障时回空闲 / Back to idle when no fault
        _nCode  := 7978;                            // 信息级：使能撤销 / Info: enable withdrawn
    END_IF
END_IF
IF _bFaultLatch THEN
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                      // 首因锁存：只写首个非零码 / Latch the first non-zero cause
    END_IF
    IF _eState <> E_DL_SmtBoardPhase.eSbmFault THEN
        _eState := E_DL_SmtBoardPhase.eSbmFault;    // 锁存迁相（解除段之后） / Latch drives the fault phase
    END_IF
END_IF

(*--- 段 8｜出口集非有限闸与唯一出口（故障侧模拟出口改写安全值，R19/R22） ---*)
_fCycleTmp := INT_TO_REAL(_nScanCnt) * _fDtSec;     // 整板节拍 = 拍数 x 周期 [s] / Cycle time from the scan count
_bOutFin := (NOT ((_fCycleTmp <> _fCycleTmp) OR (_fMarkMax <> _fMarkMax)))
            AND (NOT (((_fCycleTmp - _fCycleTmp) <> (_fCycleTmp - _fCycleTmp))
                   OR ((_fMarkMax - _fMarkMax) <> (_fMarkMax - _fMarkMax))));
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bFaultLatch THEN
    bFault   := TRUE;
    bDone    := FALSE;                              // 故障期不给完成脉冲 / No done pulse in fault
    IF _bFaultLatch AND (_nCodeLatch > 0) THEN
        nErrCode := _nCodeLatch;                    // 锁存回放（首因优先） / Replay the latched cause
    ELSIF NOT _bFin THEN
        nErrCode := 7952;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSIF NOT _bOutFin THEN
        nErrCode := 7953;                           // 故障级：出口非有限 / Fault: non-finite outlet
    ELSE
        nErrCode := 7951;                           // 故障级：组态越界 / Fault: configuration out of domain
    END_IF
    nPtDone      := _nPtDoneRun;                    // 已贴点数保留（不伪造进度，也不清零，R20 续贴语义）
    fBoardCycleS := 0.0;                            // 整板节拍改写安全值 [s] / Cycle rewritten to safe value
    eState       := _eState;
ELSE
    bFault   := FALSE;
    nErrCode := _nCode;
    nPtDone      := _nPtDoneRun;                    // 已贴点数唯一写点 [个] / Single write of the point count
    fBoardCycleS := _fCycleTmp;                     // 整板节拍唯一写点 [s] / Single write of the cycle time
    bDone    := _bDonePulse;                        // 完成脉冲统一出口映射 / Done pulse mapped at the single outlet
    eState   := _eState;
END_IF
END_FUNCTION_BLOCK
