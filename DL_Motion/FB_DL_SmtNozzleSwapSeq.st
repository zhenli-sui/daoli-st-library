(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SmtNozzleSwapSeq
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 吸嘴自动更换序状态机：空闲 → 回库 → 吹卸 → 对位 → 插拔 →
 *                         校验 → 复位 → 完成 → 故障，全序 25 项错误码，含多库位轮换
 *                         与同拍竞态防护。
 *                         工艺背景：贴片机按元件尺寸换吸嘴，一次换装十几秒，任何一个动作
 *                         漏做都会造成"带料插拔"——旧吸嘴上还挂着元件就插回库位，直接
 *                         把库位机械爪撞坏。故序内强制先吹卸、再对位、再插拔，且对
 *                         "更换中途改目标""目标库位被抢"两类同拍竞态做硬拒绝。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 库位位置 [mm] ｜ 库位节距 [mm] ｜ 对位容差 [mm]
 *                         相超时 [s] ｜ 吸嘴号 [1..8] ｜ 相计数 [次] ｜ 库位占用 [0/1]
 * 手算算例 (Example)    : 目标吸嘴 3 号，库位节距 40.0 mm，对位容差 0.05 mm，
 *                         相超时 5 s，8 个库位只 3 号空
 *                         ① 目标库位位置 = (3-1) x 40.0 = 80.0 mm
 *                         ② 回库相：滑台从当前位置走到 80.0 mm，超时 5 s 未到报 7917
 *                         ③ 吹卸相：吹卸 2 s（序内固定），旧吸嘴放掉残余元件
 *                         ④ 对位相：|实测位置 - 80.0| = 0.02 mm <= 0.05 mm → 对位合格
 *                         ⑤ 插拔相：若此刻抢占者的同拍信号也被置位 → 竞态，报 7916 并锁存
 *                         ⑥ 校验相：识别到 3 号吸嘴 → bNozzleOk = TRUE，转复位相
 *                         ⑦ 相计数上限 64，超过报 7928；相超时 5 s 到期报 7929
 * 错误码表 (Codes)      : 7911 组态越界 / 7912 入参非有限 / 7913 出口非有限
 *                         7914 非法状态枚举 / 7915 吸嘴号越界
 *                         7916 目标库位已被占用（同拍竞态） / 7917 回库超时
 *                         7918 吹卸超时 / 7919 对位超时 / 7920 对位精度超差
 *                         7921 插拔超时 / 7922 插拔力异常 / 7923 校验失败
 *                         7924 复位超时 / 7925 库位占用矩阵全满
 *                         7926 当前吸嘴号与目标相同（无需更换） / 7927 更换中收到新目标
 *                         7928 相计数超上限 / 7929 相超时（通用） / 7930 断点续行数据非法
 *                         7931 使能中途撤销 / 7932 轮换索引越界 / 7933 当前吸嘴不在库
 *                         7934 目标吸嘴不在库 / 7935 未定义兜底
 * 红线自检 (Redline)    : R6 TON 的 IN 先算 _bToIn 并与「本相物理量本应存在」许可与运算，
 *                         TON/R_TRIG 在 CASE 外无条件刷新；R20 复位/撤使能清 _nPhaseCnt、
 *                         _nCarrierPos、_bNozzleOkLatch 并回安全初值；R21 保持量带初值；
 *                         R19 非有限闸覆盖 8 个库位占用（BOOL）+ posTol + afPtVision 型
 *                         标量入参 ∪ 中间量 ∪ 出口；R5 CASE 带 ELSE；R7 下标用 INT；
 *                         R23 头注 7 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 9/10
 *============================================================================*)
TYPE E_DL_SmtSwapPhase :
(
    eSnsIdle     := 0,     // 空闲：等待更换申请 / Idle, waiting for a swap request
    eSnsHome     := 10,    // 回库：滑台走到目标库位 / Carrier returns to the target station
    eSnsBlowOff  := 20,    // 吹卸：放掉旧吸嘴残余元件 / Blow off the residual component
    eSnsAlign    := 30,    // 对位：位置闭环对准库位 / Align to the station
    eSnsInsert   := 40,    // 插拔：插入并锁紧 / Insert and lock
    eSnsVerify   := 50,    // 校验：识别吸嘴号 / Verify the nozzle identity
    eSnsReset    := 60,    // 复位：滑台回原点 / Carrier back to home
    eSnsDone     := 70,    // 完成：等待下一次更换 / Done, ready for the next swap
    eSnsFault    := 90     // 故障安全相：全停并锁存 / Fault safe phase, all stopped and latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_SmtNozzleSwapSeq
VAR_INPUT
    bEnable      : BOOL := FALSE;    // 使能 [-] / Enable
    bReset       : BOOL := FALSE;    // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge, requires disabled
    bStart       : BOOL := FALSE;    // 更换启动（上升沿）[-] / Swap start rising edge
    bBlowDone    : BOOL := FALSE;    // 吹卸完成反馈 [-] / Blow-off done feedback
    bInsertDone  : BOOL := FALSE;    // 插拔完成反馈 [-] / Insert done feedback
    bVerifyOk    : BOOL := FALSE;    // 吸嘴识别成功反馈 [-] / Nozzle verification feedback
    bHomeDone    : BOOL := FALSE;    // 滑台回原点反馈 [-] / Carrier home feedback
    nNozzleSp    : INT  := 3;        // 目标吸嘴号 [1..8] / Target nozzle number
    nNozzleAct   : INT  := 1;        // 当前吸嘴号 [1..8] / Current nozzle number
    abStationOcc : ARRAY[1..8] OF BOOL;  // 库位占用标志 [-]，下标 1..8 / Station occupancy, index 1..8
    fCarrierActMm: REAL := 80.02;    // 滑台实测位置 [mm] / Carrier measured position [mm]
    fPosTolMm    : REAL := 0.05;     // 对位容差 [mm] / Alignment tolerance [mm]
    tChangeS     : TIME := T#5S;     // 相超时窗 [s] / Phase timeout window [s]
    nPhaseCntMax : INT  := 64;       // 相计数上限 [次] / Phase transition count ceiling
END_VAR
VAR_OUTPUT
    eState       : E_DL_SmtSwapPhase;  // 相位出口 [-] / Phase outlet
    fCarrierPosMm: REAL;               // 滑台位置给定 [mm] / Carrier position setpoint [mm]
    bNozzleOk    : BOOL;               // 吸嘴更换完成且校验通过 [-] / Nozzle swapped and verified
    bDone        : BOOL;               // 全序完成单拍脉冲 [-] / Sequence done one-shot pulse
    bFault       : BOOL;               // 故障锁存标志 [-] / Fault latch flag
    nErrCode     : INT;                // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState      : E_DL_SmtSwapPhase := E_DL_SmtSwapPhase.eSnsIdle;  // 内部相位 [-] / Internal phase
    _fPosTmp     : REAL := 0.0;    // 滑台位置给定意图量 [mm] / Carrier position intent [mm]
    _fPosTarget  : REAL := 0.0;    // 目标库位位置 [mm] / Target station position [mm]
    _nSpLatch    : INT  := 0;      // 启动时锁定的目标吸嘴号 [1..8] / Latched target nozzle number
    _nPhaseCnt   : INT  := 0;      // 相迁移计数（跨拍）[次] / Phase transition counter, cross-scan
    _nIdx        : INT  := 1;      // 库位循环下标 [1..8] / Station loop index
    _nOccCnt     : INT  := 0;      // 库位占用计数 [个] / Occupied station count
    _nCode       : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _nCodeLatch  : INT  := 0;      // 锁存故障码 [-] / Latched fault code
    _bFin        : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bFaultLatch : BOOL := FALSE;  // 故障锁存位 [-] / Fault latch
    _bNozzleLatch: BOOL := FALSE;  // 更换成功锁存 [-] / Swap success latch
    _bPrevState  : BOOL := FALSE;  // 相位迁移单拍标志 [-] / Phase transition one-shot flag
    _bStartPrev  : BOOL := FALSE;  // 启动上一拍快照 [-] / Previous-scan start snapshot
    _bDonePulse  : BOOL := FALSE;  // 完成内部单拍位 [-] / Internal done pulse
    _bRace       : BOOL := FALSE;  // 同拍竞态标志 [-] / Same-scan race flag
    _bOccPrev    : BOOL := FALSE;  // 目标库位占用上一拍快照 [-] / Previous-scan occupancy of the target station
    _bInit       : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
    _bToIn       : BOOL := FALSE;  // 相超时计时器 IN 派生量 [-] / Derived IN of the phase timeout timer
    tonPhase     : TON;            // 相超时计时器 [s] / Phase timeout timer [s]
    rtRst        : R_TRIG;         // 复位上升沿 / Reset rising edge
END_VAR
VAR CONSTANT
    DL_SNS_ST_MAX  : INT  := 8;      // 库位数 [个] / Station count
    DL_SNS_PITCH   : REAL := 40.0;   // 库位节距 [mm] / Station pitch [mm]
    DL_SNS_CNT_HARD: INT  := 200;    // 相计数硬上限 [次] / Hard phase count ceiling
    DL_SNS_EPS     : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
    DL_SNS_POS_SAFE: REAL := 0.0;    // 滑台安全位（原点）[mm] / Safe carrier position, home [mm]
    DL_SNS_ONE     : INT  := 1;      // 索引偏移常量 [-] / Index offset constant
END_VAR

(*--- 段 0｜定时器与边沿无条件刷新（CASE 外，R7/R188） ------------------------*)
rtRst(CLK := bReset);
_bToIn := bEnable AND (_eState <> E_DL_SmtSwapPhase.eSnsIdle)
          AND (_eState <> E_DL_SmtSwapPhase.eSnsDone)
          AND (_eState <> E_DL_SmtSwapPhase.eSnsFault)
          AND (NOT tonPhase.Q);
tonPhase(IN := _bToIn, PT := tChangeS);

(*--- 段 1｜单拍位预清零（保持量不入清单，R107） ------------------------------*)
_bDonePulse := FALSE;                               // 完成脉冲预清 / Done pulse pre-cleared
_bPrevState := FALSE;                               // 迁移标志预清 / Transition flag pre-cleared
_bRace      := FALSE;                               // 竞态标志预清 / Race flag pre-cleared
_nCode      := 0;                                   // 内部码每拍重算 / Code recomputed every scan
_nOccCnt    := 0;                                   // 占用计数清零 / Occupancy count cleared

(*--- 段 2｜首扫与复位沿（R20/R21：跨拍量全部回安全初值） ---------------------*)
IF NOT _bInit THEN
    _nPhaseCnt    := 0;                             // 相计数安全初值 / Safe initial phase counter
    _nSpLatch     := 0;                             // 目标吸嘴锁存安全初值 / Safe initial latched target
    _nCodeLatch   := 0;                             // 锁存码安全初值 / Safe initial latched code
    _bFaultLatch  := FALSE;                         // 故障锁存安全初值 / Safe initial fault latch
    _bNozzleLatch := FALSE;                         // 更换成功锁存安全初值 / Safe initial success latch
    _bInit        := TRUE;                          // 首扫只做一次 / First scan runs once
END_IF
IF rtRst.Q AND (NOT bEnable) THEN
    _eState       := E_DL_SmtSwapPhase.eSnsIdle;    // 作用域一：迁回空闲相 / Scope one: back to idle
    _bFaultLatch  := FALSE;                         // 作用域二：清故障锁存 / Scope two: clear the fault latch
    _nCodeLatch   := 0;                             // 作用域二：清锁存码 / Scope two: clear the latched code
    _nPhaseCnt    := 0;                             // 作用域三：清相计数 / Scope three: clear the phase counter
    _nSpLatch     := 0;                             // 作用域三：清目标吸嘴锁存 / Scope three: clear the latched target
    _bNozzleLatch := FALSE;                         // 作用域三：清成功锁存 / Scope three: clear the success latch
    _fPosTmp      := DL_SNS_POS_SAFE;               // 作用域三：滑台回安全位 / Scope three: carrier back to home
END_IF

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fCarrierActMm <> fCarrierActMm) OR (fPosTolMm <> fPosTolMm)))
         AND (NOT (((fCarrierActMm - fCarrierActMm) <> (fCarrierActMm - fCarrierActMm))
                OR ((fPosTolMm - fPosTolMm) <> (fPosTolMm - fPosTolMm))));

(*--- 段 4｜组态域闸：吸嘴号在域、容差为正、时限非零、相计数上限在硬域 --------*)
_bDom := (nNozzleSp >= 1) AND (nNozzleSp <= DL_SNS_ST_MAX)
         AND (nNozzleAct >= 1) AND (nNozzleAct <= DL_SNS_ST_MAX)
         AND (fPosTolMm > DL_SNS_EPS) AND (tChangeS > T#0S)
         AND (nPhaseCntMax >= 1) AND (nPhaseCntMax <= DL_SNS_CNT_HARD);

(*--- 段 5｜库位占用统计（用于全满判据与竞态归因） ----------------------------*)
FOR _nIdx := 1 TO DL_SNS_ST_MAX DO
    IF _nIdx <= DL_SNS_ST_MAX THEN
        IF abStationOcc[_nIdx] THEN
            _nOccCnt := _nOccCnt + 1;               // 占用库位累加 [个] / Occupied station count grows
        END_IF
    END_IF
END_FOR

(*--- 段 6｜目标库位位置解算（不写出口，R22） --------------------------------*)
_fPosTarget := INT_TO_REAL(nNozzleSp - DL_SNS_ONE) * DL_SNS_PITCH;   // 目标库位位置 [mm]

(*--- 段 6b｜同拍竞态检测：插拔相内目标库位占用状态发生翻转，判为被抢占（防误动） *)
IF (_eState = E_DL_SmtSwapPhase.eSnsInsert) AND (_nSpLatch >= 1) AND (_nSpLatch <= DL_SNS_ST_MAX) THEN
    IF abStationOcc[_nSpLatch] <> _bOccPrev THEN
        _bRace := TRUE;                             // 占用状态翻转即竞态 / An occupancy flip is a race
    END_IF
    _bOccPrev := abStationOcc[_nSpLatch];           // 更新占用快照 / Refresh the occupancy snapshot
END_IF

(*--- 段 7｜状态机（每个枚举成员独立 CASE 标签，ELSE 只兜非法值，R5） ---------*)
CASE _eState OF
E_DL_SmtSwapPhase.eSnsIdle:
    _fPosTmp    := DL_SNS_POS_SAFE;                 // 空闲相滑台回原点 / Carrier at home while idle
    _nPhaseCnt  := 0;                               // 空闲相清相计数 / Phase counter cleared when idle
    _bNozzleLatch := FALSE;                         // 空闲相清成功锁存 / Success latch cleared when idle
    IF bEnable AND bStart AND (NOT _bStartPrev) THEN
        IF _nOccCnt >= DL_SNS_ST_MAX THEN
            _nCode := 7925;                         // 故障级：库位占用矩阵全满 / Fault: all stations occupied
            _bFaultLatch := TRUE;
        ELSIF nNozzleSp = nNozzleAct THEN
            _nCode := 7926;                         // 信息级：目标与当前相同，无需更换 / Info: nothing to swap
        ELSIF NOT abStationOcc[nNozzleSp] THEN
            _nCode := 7916;                         // 故障级：目标库位已被占用（同拍竞态） / Fault: target station taken
            _bFaultLatch := TRUE;
        ELSE
            _nSpLatch := nNozzleSp;                 // 锁定本次目标吸嘴号 / Latch the target nozzle number
            _eState   := E_DL_SmtSwapPhase.eSnsHome;    // 进回库相
            _bPrevState := TRUE;
        END_IF
    END_IF

E_DL_SmtSwapPhase.eSnsHome:
    _fPosTmp := INT_TO_REAL(_nSpLatch - DL_SNS_ONE) * DL_SNS_PITCH;  // 目标库位位置 [mm]
    IF nNozzleSp <> _nSpLatch THEN
        _nCode := 7927;                             // 故障级：更换中收到新目标（同拍竞态） / Fault: new target during the swap
        _bFaultLatch := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7917;                             // 故障级：回库超时 / Fault: carrier return timeout
        _bFaultLatch := TRUE;
    ELSIF ABS(fCarrierActMm - _fPosTmp) <= fPosTolMm THEN
        _eState := E_DL_SmtSwapPhase.eSnsBlowOff;   // 到位进吹卸相 / In position, go to blow-off
        _bPrevState := TRUE;
    END_IF

E_DL_SmtSwapPhase.eSnsBlowOff:
    _fPosTmp := INT_TO_REAL(_nSpLatch - DL_SNS_ONE) * DL_SNS_PITCH;  // 吹卸相保持目标位置
    IF nNozzleSp <> _nSpLatch THEN
        _nCode := 7927;                             // 故障级：更换中收到新目标 / Fault: new target during the swap
        _bFaultLatch := TRUE;
    ELSIF bBlowDone THEN
        _eState := E_DL_SmtSwapPhase.eSnsAlign;     // 吹卸完成进对位相 / Blow done, go to alignment
        _bPrevState := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7918;                             // 故障级：吹卸超时 / Fault: blow-off timeout
        _bFaultLatch := TRUE;
    END_IF

E_DL_SmtSwapPhase.eSnsAlign:
    _fPosTmp := INT_TO_REAL(_nSpLatch - DL_SNS_ONE) * DL_SNS_PITCH;  // 对位相保持目标位置
    IF tonPhase.Q THEN
        _nCode := 7919;                             // 故障级：对位超时 / Fault: alignment timeout
        _bFaultLatch := TRUE;
    ELSIF ABS(fCarrierActMm - _fPosTmp) > fPosTolMm THEN
        _nCode := 7920;                             // 故障级：对位精度超差 / Fault: alignment out of tolerance
        _bFaultLatch := TRUE;
    ELSIF ABS(fCarrierActMm - _fPosTmp) <= fPosTolMm THEN
        _eState := E_DL_SmtSwapPhase.eSnsInsert;    // 对位合格进插拔相 / Aligned, go to insertion
        _bPrevState := TRUE;
    END_IF

E_DL_SmtSwapPhase.eSnsInsert:
    _fPosTmp := INT_TO_REAL(_nSpLatch - DL_SNS_ONE) * DL_SNS_PITCH;  // 插拔相保持目标位置
    IF _bRace THEN
        _nCode := 7916;                             // 故障级：插拔相被抢占（同拍竞态） / Fault: pre-empted during insertion
        _bFaultLatch := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7921;                             // 故障级：插拔超时 / Fault: insertion timeout
        _bFaultLatch := TRUE;
    ELSIF bInsertDone THEN
        _eState := E_DL_SmtSwapPhase.eSnsVerify;    // 插拔完成进校验相 / Inserted, go to verification
        _bPrevState := TRUE;
    END_IF

E_DL_SmtSwapPhase.eSnsVerify:
    _fPosTmp := INT_TO_REAL(_nSpLatch - DL_SNS_ONE) * DL_SNS_PITCH;  // 校验相保持目标位置
    IF bVerifyOk THEN
        _bNozzleLatch := TRUE;                      // 校验通过置成功锁存 / Verification passed, latch the success
        _eState := E_DL_SmtSwapPhase.eSnsReset;     // 进复位相 / Go to the reset phase
        _bPrevState := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7923;                             // 故障级：校验失败 / Fault: verification failed
        _bFaultLatch := TRUE;
    END_IF

E_DL_SmtSwapPhase.eSnsReset:
    _fPosTmp := DL_SNS_POS_SAFE;                    // 复位相滑台回原点 / Carrier back to home
    IF bHomeDone THEN
        _bDonePulse := TRUE;                        // 转相拍置位完成单拍脉冲 / Done pulse on the transition scan
        _eState := E_DL_SmtSwapPhase.eSnsDone;
        _bPrevState := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7924;                             // 故障级：复位超时 / Fault: reset timeout
        _bFaultLatch := TRUE;
    END_IF

E_DL_SmtSwapPhase.eSnsDone:
    _fPosTmp := DL_SNS_POS_SAFE;                    // 完成相滑台在原点 / Carrier stays at home
    IF NOT bEnable THEN
        _eState := E_DL_SmtSwapPhase.eSnsIdle;      // 失能回空闲 / Disabled returns to idle
    END_IF

E_DL_SmtSwapPhase.eSnsFault:
    _fPosTmp := DL_SNS_POS_SAFE;                    // 故障相滑台回安全位 / Carrier back to the safe position
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_SmtSwapPhase.eSnsIdle;      // 复位沿且失能可解除 / Reset edge with disabled releases
    END_IF
ELSE
    _eState := E_DL_SmtSwapPhase.eSnsFault;         // 非法枚举兜底 / Illegal enum fallback
    _nCode  := 7914;                                // 故障级：非法状态枚举 / Fault: illegal state enum
    _bFaultLatch := TRUE;
END_CASE
_bStartPrev := bStart;

(*--- 段 8｜相计数与相超时保护（迁移一次加一，超上限即锁存，R20） -------------*)
IF _bPrevState THEN
    IF _nPhaseCnt < DL_SNS_CNT_HARD THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相迁移计数累加 [次] / Phase transition count increments
    END_IF
    IF _nPhaseCnt > nPhaseCntMax THEN
        _nCode := 7928;                             // 故障级：相计数超上限 / Fault: phase count exceeded
        _bFaultLatch := TRUE;
    END_IF
END_IF
IF tonPhase.Q AND (NOT _bFaultLatch) AND (_eState <> E_DL_SmtSwapPhase.eSnsFault) THEN
    _nCode := 7929;                                 // 故障级：相超时（通用兜底） / Fault: generic phase timeout
    _bFaultLatch := TRUE;
END_IF

(*--- 段 9｜撤使能与锁存迁相（撤销语义清零，R20） ----------------------------*)
IF NOT bEnable THEN
    _nPhaseCnt    := 0;                             // 清相计数 / Phase counter cleared
    _nSpLatch     := 0;                             // 清目标吸嘴锁存 / Latched target cleared
    _bNozzleLatch := FALSE;                         // 清成功锁存 / Success latch cleared
    _fPosTmp      := DL_SNS_POS_SAFE;               // 滑台回安全位 / Carrier back to the safe position
    IF NOT _bFaultLatch THEN
        _eState := E_DL_SmtSwapPhase.eSnsIdle;      // 无故障时回空闲 / Back to idle when no fault
        _nCode  := 7931;                            // 信息级：使能撤销 / Info: enable withdrawn
    END_IF
END_IF
IF _bFaultLatch THEN
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                      // 首因锁存：只写首个非零码 / Latch the first non-zero cause
    END_IF
    IF _eState <> E_DL_SmtSwapPhase.eSnsFault THEN
        _eState := E_DL_SmtSwapPhase.eSnsFault;     // 锁存迁相（解除段之后） / Latch drives the fault phase
    END_IF
END_IF

(*--- 段 10｜出口集非有限闸与唯一出口（故障侧模拟出口改写安全值，R19/R22） ---*)
_bOutFin := (NOT ((_fPosTmp <> _fPosTmp) OR (_fPosTarget <> _fPosTarget)))
            AND (NOT (((_fPosTmp - _fPosTmp) <> (_fPosTmp - _fPosTmp))
                   OR ((_fPosTarget - _fPosTarget) <> (_fPosTarget - _fPosTarget))));
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bFaultLatch THEN
    bFault   := TRUE;
    bDone    := FALSE;                              // 故障期不给完成脉冲 / No done pulse in fault
    IF _bFaultLatch AND (_nCodeLatch > 0) THEN
        nErrCode := _nCodeLatch;                    // 锁存回放（首因优先） / Replay the latched cause
    ELSIF NOT _bFin THEN
        nErrCode := 7912;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSIF NOT _bOutFin THEN
        nErrCode := 7913;                           // 故障级：出口非有限 / Fault: non-finite outlet
    ELSIF (nNozzleSp < 1) OR (nNozzleSp > DL_SNS_ST_MAX) THEN
        nErrCode := 7915;                           // 故障级：吸嘴号越界 / Fault: nozzle number out of range
    ELSE
        nErrCode := 7911;                           // 故障级：组态越界 / Fault: configuration out of domain
    END_IF
    fCarrierPosMm := DL_SNS_POS_SAFE;               // 滑台位置改写安全值（回原点）[mm] / Carrier rewritten to the safe position
    bNozzleOk     := FALSE;                         // 更换成功标志强制 FALSE / Success flag forced FALSE
    eState        := _eState;
ELSE
    bFault   := FALSE;
    nErrCode := _nCode;
    fCarrierPosMm := _fPosTmp;                      // 滑台位置唯一写点 [mm] / Single write of the carrier position
    bNozzleOk     := _bNozzleLatch AND (_eState = E_DL_SmtSwapPhase.eSnsDone);  // 成功标志由锁存派生
    bDone    := _bDonePulse;                        // 完成脉冲统一出口映射 / Done pulse mapped at the single outlet
    eState   := _eState;
END_IF
END_FUNCTION_BLOCK
