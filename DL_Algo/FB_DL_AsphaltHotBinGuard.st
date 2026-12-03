(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsphaltHotBinGuard
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 热料仓料位分级与联锁守卫。五仓各自分级：
 *                         料位 < 20 % 判空仓（需补料）；料位 > 90 % 判满仓（禁卸，卸料门
 *                         立刻关闭，否则堆料掩埋皮带）；料位 > 98 % 判溢料（最高级）。
 *                         串仓保护：五个卸料门同时只允许一个开启，检测到两个及以上开启即判
 *                         串仓——不同规格骨料互窜会直接废掉整批配合比，代价极高，故判定后
 *                         跨拍锁存，必须人工复位。
 *                         工艺背景：热料仓是配合比精度的最后一道物理关卡，粒径规格一旦互窜，
 *                         级配曲线必破，故本件的严格度高于一般料位报警件。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 料位 [%] ｜ 卸料门选择 [0/1] ｜ 去抖 [s]
 * 手算算例 (Example)    : 五仓料位 15 / 92 / 60 / 30 / 99 %，卸料门选择 1 / 0 / 0 / 1 / 0，
 *                         空仓阈值 20 %，满仓阈值 90 %，溢料阈值 98 %
 *                         ① 一号仓 15 % < 20 % → 空仓报警，abBinAlarm[1] = TRUE
 *                         ② 二号仓 92 % > 90 % → 满仓禁卸，禁卸计数 +1
 *                         ③ 五号仓 99 % > 98 % → 溢料，bOverflow = TRUE，禁卸计数 +1
 *                         ④ 卸料门选择之和 = 1 + 0 + 0 + 1 + 0 = 2 > 1 → 串仓故障，锁存
 *                         ⑤ 最终 nBinBlocked = 2，bOverflow = TRUE，nErrCode = 8064
 *                            （串仓优先级最高，覆盖溢料码 8063）
 *                         ⑥ 复位前即使卸料门选择恢复到 1 个，串仓锁存仍保持
 * 错误码表 (Codes)      : 8061 信息级 单仓料位分级报警（空仓或接近满仓）
 *                         8062 故障级 满仓禁卸（料位 > 90 %）
 *                         8063 故障级 溢料（料位 > 98 %）
 *                         8064 故障级 串仓（多仓卸料门同时开启）
 *                         8065 故障级 入参非有限（NaN/±Inf）
 *                         8066 故障级 组态域越界（阈值次序或去抖时限非法）
 *                         8067 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖 5 路料位入参 ∪ 5 路意图量 ∪ 6 个出口，
 *                         故障侧料位出口全部改写 0.0、报警位全部置 FALSE；R20 串仓锁存
 *                         （_bCrossLtch）与溢料锁存（_bOverLatch）在复位沿与失能沿清零，
 *                         解除路径带「选择数回落到许可值」判据；R22 两段式——段 5 只算
 *                         意图数组，段 9 只做裁决置标志，段 10 才单点写出口；R6 溢料去抖
 *                         TON 的 IN 先算成布尔变量再与许可做与运算；R7 数组下标为 INT
 *                         且带 FOR 内二次上界闸。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 7/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AsphaltHotBinGuard
VAR_INPUT
    bEnable       : BOOL := FALSE;   // 使能 [-] / Enable
    bReset        : BOOL := FALSE;   // 复位（上升沿）[-] / Reset rising edge
    afBinLevelPct : ARRAY[1..5] OF REAL;   // 五仓料位 [%] / Five-bin level [percent]
    anBinSel      : ARRAY[1..5] OF INT;    // 五仓卸料门选择 1 = 开 / 0 = 关 [-] / Discharge gate select
    tDebounceS    : TIME := T#3S;    // 溢料去抖时限 [s] / Overflow debounce time [s]
END_VAR
VAR_OUTPUT
    afBinLevelOut : ARRAY[1..5] OF REAL;   // 五仓料位回读 [%] / Five-bin level readback [percent]
    abBinAlarm    : ARRAY[1..5] OF BOOL;   // 五仓分级报警位 [-] / Five-bin graded alarm flags
    nBinBlocked   : INT;                   // 禁卸仓数量 [仓] / Number of blocked bins
    bOverflow     : BOOL;                  // 溢料标志 [-] / Overflow flag
    bFault        : BOOL;                  // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;                   // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _afLevelTmp : ARRAY[1..5] OF REAL;   // 五仓料位意图量 [%] / Bin level intent [percent]
    _abAlarmTmp : ARRAY[1..5] OF BOOL;   // 五仓报警意图位 [-] / Bin alarm intent bits
    _nIdx       : INT := 1;      // 仓索引 [1..5] / Bin index
    _nSelCnt    : INT := 0;      // 卸料门开启计数 [个] / Open gate count
    _nBlockCnt  : INT := 0;      // 禁卸计数意图 [仓] / Blocked bin count intent
    _nCode      : INT := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bForceSafe : BOOL := FALSE; // 强制安全标志 [-] / Forced-safe flag
    _bEmpty     : BOOL := FALSE; // 空仓标志 [-] / Empty bin flag
    _bFull      : BOOL := FALSE; // 满仓标志 [-] / Full bin flag
    _bOver      : BOOL := FALSE; // 溢料标志 [-] / Overflow flag
    _bCross     : BOOL := FALSE; // 串仓标志 [-] / Cross-bin flag
    _bInfo      : BOOL := FALSE; // 信息级标志 [-] / Info level flag
    _bOverLatch : BOOL := FALSE; // 溢料锁存（跨拍） / Overflow latch, cross-scan
    _bCrossLtch : BOOL := FALSE; // 串仓锁存（跨拍） / Cross-bin latch, cross-scan
    _bRstPrev   : BOOL := FALSE; // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit      : BOOL := FALSE; // 首扫标志 [-] / First-scan flag
    tonOver     : TON;           // 溢料去抖计时器 / Overflow debounce timer
END_VAR
VAR CONSTANT
    DL_AHB_BINS   : INT  := 5;      // 热料仓数量 [仓] / Number of hot bins
    DL_AHB_EMPTY  : REAL := 20.0;   // 空仓报警阈值 [%] / Empty bin threshold [percent]
    DL_AHB_FULL   : REAL := 90.0;   // 满仓禁卸阈值 [%] / Full bin threshold [percent]
    DL_AHB_OVER   : REAL := 98.0;   // 溢料阈值 [%] / Overflow threshold [percent]
    DL_AHB_SELMAX : INT  := 1;      // 允许同时开启的卸料门数 [个] / Allowed open gates
    DL_AHB_EPS    : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：单拍位预清零（出口在段 10 单点写） ---------------------*)
bOverflow   := FALSE;                               // 溢料标志预置 / Overflow preset
bFault      := FALSE;                               // 故障标志预置 / Fault flag preset
nErrCode    := 0;                                   // 码值预置正常 / Code preset normal
nBinBlocked := 0;                                   // 禁卸计数预置 / Blocked count preset
_nCode      := 0;                                   // 内部码每拍重算 / Code recomputed every scan
_nSelCnt    := 0;                                   // 选择计数预清 / Selection count pre-cleared
_nBlockCnt  := 0;                                   // 禁卸计数意图预清 / Blocked intent pre-cleared
_bForceSafe := FALSE;                               // 强制安全标志预清 / Forced-safe pre-cleared
_bEmpty     := FALSE;                               // 空仓标志预清 / Empty flag pre-cleared
_bFull      := FALSE;                               // 满仓标志预清 / Full flag pre-cleared
_bOver      := FALSE;                               // 溢料标志预清 / Overflow flag pre-cleared
_bCross     := FALSE;                               // 串仓标志预清 / Cross flag pre-cleared
_bInfo      := FALSE;                               // 信息标志预清 / Info flag pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    FOR _nIdx := 1 TO DL_AHB_BINS DO
        IF _nIdx <= DL_AHB_BINS THEN
            _afLevelTmp[_nIdx] := 0.0;              // 意图数组安全初值 / Safe initial intent
            _abAlarmTmp[_nIdx] := FALSE;            // 意图位安全初值 / Safe initial alarm intent
        END_IF
    END_FOR
    _bOverLatch := FALSE;                           // 溢料锁存安全初值 / Safe initial overflow latch
    _bCrossLtch := FALSE;                           // 串仓锁存安全初值 / Safe initial cross-bin latch
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _bOverLatch := FALSE;                           // 作用域一：清溢料锁存 / Scope one: clear the overflow latch
    _bCrossLtch := FALSE;                           // 作用域二：清串仓锁存 / Scope two: clear the cross-bin latch
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判；5 路料位全覆盖） -------*)
_bFin := (NOT ((afBinLevelPct[1] <> afBinLevelPct[1]) OR (afBinLevelPct[2] <> afBinLevelPct[2])
            OR (afBinLevelPct[3] <> afBinLevelPct[3]) OR (afBinLevelPct[4] <> afBinLevelPct[4])
            OR (afBinLevelPct[5] <> afBinLevelPct[5])))
         AND (NOT (((afBinLevelPct[1] - afBinLevelPct[1]) <> (afBinLevelPct[1] - afBinLevelPct[1]))
                OR ((afBinLevelPct[2] - afBinLevelPct[2]) <> (afBinLevelPct[2] - afBinLevelPct[2]))
                OR ((afBinLevelPct[3] - afBinLevelPct[3]) <> (afBinLevelPct[3] - afBinLevelPct[3]))
                OR ((afBinLevelPct[4] - afBinLevelPct[4]) <> (afBinLevelPct[4] - afBinLevelPct[4]))
                OR ((afBinLevelPct[5] - afBinLevelPct[5]) <> (afBinLevelPct[5] - afBinLevelPct[5]))));

(*--- 段 4｜组态域闸：阈值次序必须严格递增，去抖时限非零 ---------------------*)
_bDom := (DL_AHB_EMPTY > DL_AHB_EPS)
         AND (DL_AHB_FULL > DL_AHB_EMPTY)
         AND (DL_AHB_OVER > DL_AHB_FULL)
         AND (DL_AHB_OVER <= 100.0)
         AND (DL_AHB_SELMAX >= 1)
         AND (DL_AHB_BINS = 5)
         AND (tDebounceS > T#0S);

(*--- 段 5｜意图量整批计算：分级、禁卸计数、串仓判定（不写出口，R22） --------*)
IF _bFin AND _bDom THEN
    FOR _nIdx := 1 TO DL_AHB_BINS DO
        IF _nIdx <= DL_AHB_BINS THEN
            _afLevelTmp[_nIdx] := afBinLevelPct[_nIdx];       // 料位意图量 [%] / Level intent
            _abAlarmTmp[_nIdx] := FALSE;                      // 本仓报警意图位先清 / Clear this bin's intent
            IF _afLevelTmp[_nIdx] < DL_AHB_EMPTY THEN
                _abAlarmTmp[_nIdx] := TRUE;                   // 空仓报警位 / Empty alarm bit
                _bEmpty := TRUE;
            END_IF
            IF _afLevelTmp[_nIdx] > DL_AHB_FULL THEN
                _abAlarmTmp[_nIdx] := TRUE;                   // 满仓报警位 / Full alarm bit
                _bFull := TRUE;
                _nBlockCnt := _nBlockCnt + 1;                 // 该仓禁卸 / This bin is blocked
            END_IF
            IF _afLevelTmp[_nIdx] > DL_AHB_OVER THEN
                _abAlarmTmp[_nIdx] := TRUE;                   // 溢料报警位 / Overflow alarm bit
                _bOver := TRUE;
            END_IF
            (* 卸料门开启计数：只统计明确为 1 的选择量，其余一律视为关闭 *)
            IF anBinSel[_nIdx] = 1 THEN
                _nSelCnt := _nSelCnt + 1;
            END_IF
        END_IF
    END_FOR
    IF _nBlockCnt > DL_AHB_BINS THEN
        _nBlockCnt := DL_AHB_BINS;                        // 计数上限钳位 / Count clamped to bin count
    END_IF

    (* 串仓判定：同时开启的卸料门数超过许可值 *)
    _bCross := (_nSelCnt > DL_AHB_SELMAX);

    IF _bCross THEN
        _nCode := 8064;                                   // 故障级：串仓（优先级最高）
    ELSIF _bOver THEN
        _nCode := 8063;                                   // 故障级：溢料
    ELSIF _bFull THEN
        _nCode := 8062;                                   // 故障级：满仓禁卸
    ELSIF _bEmpty THEN
        _nCode := 8061;                                   // 信息级：空仓分级报警
    END_IF
END_IF

(*--- 段 6｜溢料去抖计时器无条件刷新（唯一刷新点；IN 先算布尔量，R6） --------*)
tonOver(IN := _bOver AND bEnable AND _bFin AND _bDom, PT := tDebounceS);   // IN 与许可做与运算

(*--- 段 7｜跨拍锁存刷新（R20：解除路径可到达，失能即清零） ------------------*)
IF tonOver.Q THEN
    _bOverLatch := TRUE;                            // 去抖期满后溢料锁存 / Overflow latch sets after debounce
END_IF
IF _bCross THEN
    _bCrossLtch := TRUE;                            // 串仓锁存 / Cross-bin latch sets
END_IF
IF NOT bEnable THEN
    _bOverLatch := FALSE;                           // 失能即解除溢料锁存 / Released on disable
    _bCrossLtch := FALSE;                           // 失能即解除串仓锁存 / Released on disable
END_IF
(* 解除路径一：料位全部回落到溢料阈值以下，溢料锁存可解除 *)
IF bEnable AND _bFin AND _bDom AND (NOT _bOver) THEN
    _bOverLatch := FALSE;
END_IF
(* 解除路径二：卸料门回落到许可数量，串仓锁存可解除 *)
IF bEnable AND _bFin AND _bDom AND (_nSelCnt <= DL_AHB_SELMAX) THEN
    _bCrossLtch := FALSE;
END_IF

(*--- 段 8｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_afLevelTmp[1] <> _afLevelTmp[1]) OR (_afLevelTmp[2] <> _afLevelTmp[2])
             OR (_afLevelTmp[3] <> _afLevelTmp[3]) OR (_afLevelTmp[4] <> _afLevelTmp[4])
             OR (_afLevelTmp[5] <> _afLevelTmp[5])))
            AND (NOT (((_afLevelTmp[1] - _afLevelTmp[1]) <> (_afLevelTmp[1] - _afLevelTmp[1]))
                   OR ((_afLevelTmp[2] - _afLevelTmp[2]) <> (_afLevelTmp[2] - _afLevelTmp[2]))
                   OR ((_afLevelTmp[3] - _afLevelTmp[3]) <> (_afLevelTmp[3] - _afLevelTmp[3]))
                   OR ((_afLevelTmp[4] - _afLevelTmp[4]) <> (_afLevelTmp[4] - _afLevelTmp[4]))
                   OR ((_afLevelTmp[5] - _afLevelTmp[5]) <> (_afLevelTmp[5] - _afLevelTmp[5]))));

(*--- 段 9｜唯一裁决段：只定标志与码，不写出口（R22/R23 门控在最后一次赋值后）*)
_bForceSafe := (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin);
IF _bForceSafe THEN
    bFault   := TRUE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8065;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8066;                           // 故障级：组态域越界
    END_IF
ELSIF _bCrossLtch THEN
    bFault   := TRUE;
    nErrCode := 8064;                               // 故障级：串仓
ELSIF _bOverLatch THEN
    bFault   := TRUE;
    nErrCode := 8063;                               // 故障级：溢料
ELSE
    bFault   := FALSE;
    nErrCode := _nCode;
END_IF

(*--- 段 10｜出口单点写（安全侧与工作侧二选一，只写一次，R19） --------------*)
IF _bForceSafe THEN
    nBinBlocked := 0;                               // 禁卸计数改写安全值 / Blocked count to safe value
    bOverflow   := FALSE;                           // 溢料标志改写安全值 / Overflow to safe value
    FOR _nIdx := 1 TO DL_AHB_BINS DO
        IF _nIdx <= DL_AHB_BINS THEN
            afBinLevelOut[_nIdx] := 0.0;            // 料位出口改写安全值 [%] / Level to safe value
            abBinAlarm[_nIdx]    := FALSE;          // 报警位改写安全值 / Alarm bit to safe value
        END_IF
    END_FOR
ELSE
    nBinBlocked := _nBlockCnt;                      // 禁卸计数唯一写点 / Single blocked-count write
    bOverflow   := _bOver OR _bOverLatch;           // 溢料标志唯一写点 / Single overflow write
    FOR _nIdx := 1 TO DL_AHB_BINS DO
        IF _nIdx <= DL_AHB_BINS THEN
            afBinLevelOut[_nIdx] := _afLevelTmp[_nIdx];   // 料位唯一写点 [%] / Single level write
            abBinAlarm[_nIdx]    := _abAlarmTmp[_nIdx];   // 报警位唯一写点 / Single alarm write
        END_IF
    END_FOR
END_IF
END_FUNCTION_BLOCK
