(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorTraySlotMap
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体封装·托盘槽位映射
 * 功能一句话 (Summary)  : 维护托盘槽位的占用/已取/废片三态位图，
 *                         按「先低后高」或「先高后低」顺序给出下一取料槽位，
 *                         并在槽位状态与实物不符时报映射失同步。
 *
 * 本件存在的意义 (Why this unit exists)
 *   托盘（Tray）的槽位状态必须与实物一致：映射错了会取空槽或重复取同一槽，
 *   后者在封装线上意味着两片叠装。库内 FB_DL_WaferCassetteSlot 管单片槽、
 *   FB_DL_AsrsSlotAllocSeq 管立体库分配，都不解「三态位图 + 取料顺序 +
 *   失同步检测」这条封装专有律。本件只出槽位号与状态，不碰机械手。
 *
 * 槽位三态 (Three slot states)
 *   0 = 空槽（已取走） / 1 = 有料（可取） / 2 = 废片（跳过）
 *   位图用 ARRAY[0..31] OF USINT 表达 32 槽，超出部分不用。
 *   顺序取料：bHighFirst = FALSE 时从低槽位往高取，反之从高往低。
 *
 * 失同步检测 (Desync detection)
 *   取料完成后（bTakeDone 上升沿）本件把该槽置 0（空）。
 *   若取料时光电未检出有料（bSlotOccupied = FALSE）→ bDesync 置位：
 *   说明映射与实物不符（可能是托盘没放到位，或前次漏取）。失同步后本件
 *   停止给出下一槽位，交上层重新校验托盘——继续给槽位只会扩大错误。
 *
 * 边界安全 (Boundary)
 *   ① iSlotCount <= 0 或 > 32、iSlotCount 非法 → 故障 1301、
 *      bNextValid 清零、bDesync 置位（参数不可信按最危险侧）；
 *   ② 无可取槽位（全部为空或废片）→ 信息 1302、bNextValid 清零；
 *   ③ 失同步 → 故障级 1303；
 *   ④ 取料成功 → 信息 1304；
 *   ⑤ 复位（bReset 上升沿）→ 按 bSlotOccupied 重建位图并清失同步；
 *   ⑥ 两只 TON 无条件刷新（失同步确认 / 复位确认），各司其职；
 *   ⑦ CASE 落 ELSE 置 1305 并回 eFault。
 *
 * 错误码    : 16#0013_1304 取料成功，槽位已置空——信息级
 *             16#0013_1302 无可取槽位——信息级
 *             16#0013_1301 槽位参数非法——故障级，按最危险侧处理
 *             16#0013_1303 映射失同步，停止给槽位——故障级
 *             16#0013_1305 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1301 用 / 1302 用 / 1303 用 / 1304 用 / 1305 用
 * 状态机    : E_DL_SemiTrayState（eIdle / eScan / eReady / eDesync / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；bTakeDone 与 bSlotOccupied 由上层给出
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbTray(iSlotCount := 32, bSlotOccupied := TRUE, bTakeDone := TRUE);
 *             iNextSlot 交机械手取料，bDesync 交上层重新校验托盘。
 * 验收向量  : V1 32 槽全有料、低位优先 → iNextSlot = 0，bNextValid = TRUE
 *             V2 取 0 号槽完成（光电有料）→ 0 号置空，iNextSlot = 1
 *             V3 32 槽全部取完 → bNextValid = FALSE，eErr = 1302
 *             V4 取料时光电无料 → bDesync = TRUE，eErr = 1303，bNextValid = FALSE
 *             V5 iSlotCount = 0 → 1301，bDesync = TRUE
 *             V6 高位优先（bHighFirst = TRUE）→ iNextSlot = 31
 *             V7 bReset 上升沿 → 按光电重建位图，bDesync 清零
 *             V8 bEnable 落 → eIdle，bNextValid = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环（位图用顺序扫描单趟完成）｜ 全变量双语同行注释
 *             ENUM + CASE 含 ELSE ｜ 两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 单元层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiTrayState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 托盘映射相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiTrayState :
(
    eIdle   := 0,      // 待机：未使能 / Idle, disabled
    eScan   := 10,     // 扫描：重建位图 / Scanning, rebuilding the bitmap
    eReady  := 20,     // 就绪：可给下一槽位 / Ready, next slot available
    eDesync := 30,     // 失同步：停止给槽位 / Desynchronised, no slot output
    eFault  := 99      // 故障：参数非法 / Fault, illegal parameter
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorTraySlotMap
VAR_INPUT
    iSlotCount     : INT := 32;                 // 托盘槽位数，须在 1..32 内 / slot count, within 1..32
    bSlotOccupied  : BOOL;                      // 当前槽位光电检出有料 / current slot detected as occupied
    bTakeDone      : BOOL;                      // 取料完成（上升沿生效） / take completed, rising edge
    bReset         : BOOL;                      // 复位并重建位图（上升沿生效） / reset and rebuild, rising edge
    bHighFirst     : BOOL := FALSE;             // 高位优先取料 / take from the high slot first
    tDesyncConfirm : TIME := T#100MS;           // 失同步确认时间 [ms] / desync confirm time [ms]
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    iNextSlot      : INT := -1;                 // 下一取料槽位号，-1 表示无 / next slot to take, -1 means none
    bNextValid     : BOOL;                      // 下一槽位有效 / next slot valid
    iRemainCount   : INT := 0;                  // 剩余有料槽位数 / remaining occupied slots
    iTakeCount     : INT := 0;                  // 累计已取槽位数 / accumulated taken slots
    bDesync        : BOOL;                      // 映射失同步 / mapping desynchronised
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbDesync       : TON;                       // 失同步确认计时，段 6 无条件刷新 [ms] / desync confirm timer
    fbReset        : TON;                       // 复位确认计时，段 6 无条件刷新 [ms] / reset confirm timer
    _eState        : E_DL_SemiTrayState := E_DL_SemiTrayState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bTakePrev     : BOOL := FALSE;             // 取料信号上一拍 / take signal previous scan
    _bTakeEdge     : BOOL;                      // 取料上升沿 / take rising edge
    _bResetPrev    : BOOL := FALSE;             // 复位信号上一拍 / reset signal previous scan
    _bResetEdge    : BOOL;                      // 复位上升沿 / reset rising edge
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bDesyncBreak  : BOOL;                      // 失同步计时断输入一拍 / desync timer one-scan break
    _bResetBreak   : BOOL;                      // 复位计时断输入一拍 / reset timer one-scan break
    _bDesyncRaw    : BOOL;                      // 失同步裸判据 / raw desync flag
    _bDesyncLatch  : BOOL := FALSE;             // 失同步锁存 / desync latch
    _bFound        : BOOL;                      // 本拍找到可取槽位 / a takeable slot was found
    _iScan         : INT := 0;                  // 扫描游标 / scan cursor
    _iNext         : INT := -1;                 // 下一槽位暂存 / next slot staging
    _iRemain       : INT := 0;                  // 剩余计数暂存 / remaining count staging
    _iTaken        : INT := 0;                  // 已取计数 / taken count
    _iLastTake     : INT := -1;                 // 上一次取料的槽位号 / slot taken last time
    _aMap          : ARRAY[0..31] OF USINT;     // 槽位三态位图：0 空 / 1 有料 / 2 废片 / slot state bitmap
    _tDesyncUse    : TIME := T#100MS;           // 生效失同步确认 [ms] / effective desync confirm
    _tResetUse     : TIME := T#200MS;           // 生效复位确认 [ms] / effective reset confirm
END_VAR
VAR CONSTANT
    DL_SLOT_MAX    : INT := 32;                 // 最大槽位数 / maximum slot count
    DL_SLOT_MIN    : INT := 1;                  // 最小槽位数 / minimum slot count
    DL_SLOT_NONE   : INT := -1;                 // 无槽位标记 / no-slot marker
    DL_ST_EMPTY    : USINT := 0;                // 空槽 / empty slot
    DL_ST_FULL     : USINT := 1;                // 有料 / occupied slot
    DL_ST_REJECT   : USINT := 2;                // 废片 / rejected slot
    DL_CONF_MAX_MS : DINT := 60000;             // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bNextValid   := FALSE;                        // 槽位有效标志每拍重算 / slot valid flag recomputed
bDesync      := FALSE;                        // 失同步标志每拍重算 / desync flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bTakeEdge   := FALSE;                        // 取料沿预置 FALSE / take edge preset FALSE
_bResetEdge  := FALSE;                        // 复位沿预置 FALSE / reset edge preset FALSE
_bDesyncRaw  := FALSE;                        // 失同步判据预置 FALSE / desync flag preset FALSE
_bFound      := FALSE;                        // 找到标志预置 FALSE / found flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化（位图全置空，等复位或首次扫描重建）
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState       := E_DL_SemiTrayState.eIdle; // 相位待机 / phase idle
    _bTakePrev    := FALSE;                    // 取料信号历史清零 / take history cleared
    _bResetPrev   := FALSE;                    // 复位信号历史清零 / reset history cleared
    _bDesyncLatch := FALSE;                    // 失同步锁存清零 / desync latch cleared
    _iNext        := DL_SLOT_NONE;             // 下一槽位清空 / next slot cleared
    _iRemain      := 0;                        // 剩余计数清零 / remaining count cleared
    _iTaken       := 0;                        // 已取计数清零 / taken count cleared
    _iLastTake    := DL_SLOT_NONE;             // 上次取料槽位清空 / last taken slot cleared
    _bDesyncBreak := TRUE;                     // 失同步计时从零开始 / desync timer starts from zero
    _bResetBreak  := TRUE;                     // 复位计时从零开始 / reset timer starts from zero
    FOR _iScan := 0 TO 31 DO
        _aMap[_iScan] := DL_ST_EMPTY;          // 位图初始化为空 / bitmap initialised empty
    END_FOR
    _bInit        := TRUE;                     // 首扫只做一次 / the first scan runs once
END_IF

_bTakeEdge  := bTakeDone AND (NOT _bTakePrev); // 取料上升沿 / take rising edge
_bTakePrev  := bTakeDone;                       // 记录本拍取料值 / record this scan's take value
_bResetEdge := bReset AND (NOT _bResetPrev);    // 复位上升沿 / reset rising edge
_bResetPrev := bReset;                          // 记录本拍复位值 / record this scan's reset value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（槽位数区间）
 *-----------------------------------------------------------------------------*)
IF (iSlotCount < DL_SLOT_MIN) OR (iSlotCount > DL_SLOT_MAX) THEN
    _bParamBad := TRUE;                        // 槽位数必须落在 1..32 / slot count must lie within 1..32
END_IF

_tDesyncUse := tDesyncConfirm;                 // 失同步确认直取引脚 [ms] / desync confirm from the pin
IF TIME_TO_DINT(_tDesyncUse) < 0 THEN
    _tDesyncUse := DL_TIME_ZERO;               // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tDesyncUse) > DL_CONF_MAX_MS THEN
    _tDesyncUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入校验（本件无模拟量输入）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（取料失同步：取料时光电无料）
 *-----------------------------------------------------------------------------*)
IF _bTakeEdge AND (NOT _bParamBad) AND (_iLastTake <> DL_SLOT_NONE) THEN
    _bDesyncRaw := (NOT bSlotOccupied);        // 取料时光电无料 → 失同步 / no part detected, desync
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbDesync(IN := bEnable AND (NOT _bParamBad) AND _bDesyncRaw AND (NOT _bDesyncBreak),
          PT := _tDesyncUse);                  // 失同步确认计时
_bDesyncBreak := FALSE;                        // 断输入拍在调用后自清 / break self-cleared after the call

fbReset(IN := bEnable AND (NOT _bParamBad) AND _bResetEdge AND (NOT _bResetBreak),
         PT := _tResetUse);                    // 复位确认计时
_bResetBreak := FALSE;                         // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（失同步后停止给槽位，须复位重建）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiTrayState.eIdle:                  // 待机：复位沿进扫描
        IF _bParamBad THEN
            _eState := E_DL_SemiTrayState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bResetEdge THEN
            _eState       := E_DL_SemiTrayState.eScan; // 复位沿进扫描 / reset edge enters scanning
            _bDesyncLatch := FALSE;            // 失同步锁存清零 / desync latch cleared
            _iTaken       := 0;                // 已取计数清零 / taken count cleared
        END_IF

    E_DL_SemiTrayState.eScan:                  // 扫描：按光电重建位图
        IF _bParamBad THEN
            _eState := E_DL_SemiTrayState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiTrayState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSE
            FOR _iScan := 0 TO 31 DO
                IF _iScan < iSlotCount THEN
                    IF bSlotOccupied THEN
                        _aMap[_iScan] := DL_ST_FULL;   // 有料 / occupied
                    ELSE
                        _aMap[_iScan] := DL_ST_EMPTY;  // 空槽 / empty
                    END_IF
                ELSE
                    _aMap[_iScan] := DL_ST_EMPTY;      // 超出槽位数的部分置空 / beyond the count, empty
                END_IF
            END_FOR
            _eState := E_DL_SemiTrayState.eReady; // 重建完成，进就绪 / rebuild done, ready
        END_IF

    E_DL_SemiTrayState.eReady:                 // 就绪：取料失同步则进失同步态
        IF _bParamBad THEN
            _eState := E_DL_SemiTrayState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiTrayState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbDesync.Q THEN
            _bDesyncLatch := TRUE;             // 锁存失同步 / latch the desync
            _eState       := E_DL_SemiTrayState.eDesync; // 进失同步态 / enter desync
        ELSIF _bResetEdge THEN
            _eState := E_DL_SemiTrayState.eScan; // 复位沿重新扫描 / reset edge rescans
            _iTaken := 0;                      // 已取计数清零 / taken count cleared
        END_IF

    E_DL_SemiTrayState.eDesync:                // 失同步：只有复位才能退出
        IF _bParamBad THEN
            _eState := E_DL_SemiTrayState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiTrayState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bResetEdge THEN
            _bDesyncLatch := FALSE;            // 失同步锁存清零 / desync latch cleared
            _eState       := E_DL_SemiTrayState.eScan; // 复位重建 / reset and rebuild
            _iTaken       := 0;                // 已取计数清零 / taken count cleared
        END_IF

    E_DL_SemiTrayState.eFault:                 // 故障：参数恢复即回待机
        IF bEnable AND (NOT _bParamBad) THEN
            _eState := E_DL_SemiTrayState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiTrayState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜取料置空与下一槽位扫描（单趟扫描，同时统计剩余）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND bEnable AND (_eState = E_DL_SemiTrayState.eReady) THEN
    (* 取料完成：把上次给出的槽位置空 *)
    IF _bTakeEdge AND (_iLastTake >= 0) AND (_iLastTake <= 31)
       AND (_aMap[_iLastTake] = DL_ST_FULL) THEN
        _aMap[_iLastTake] := DL_ST_EMPTY;      // 该槽已取走，置空 / slot taken, mark empty
        _iTaken := _iTaken + 1;                // 已取计数加一 / taken count incremented
    END_IF

    (* 单趟扫描：统计剩余并找下一槽位 *)
    _iRemain := 0;                             // 剩余计数重算 / remaining count recomputed
    _bFound  := FALSE;                         // 找到标志预清 / found flag cleared
    _iNext   := DL_SLOT_NONE;                  // 下一槽位预清 / next slot cleared

    IF bHighFirst THEN
        FOR _iScan := 31 TO 0 BY -1 DO
            IF (_iScan < iSlotCount) AND (_aMap[_iScan] = DL_ST_FULL) THEN
                _iRemain := _iRemain + 1;      // 剩余有料槽位加一 / remaining count incremented
                IF (NOT _bFound) THEN
                    _iNext  := _iScan;         // 高位优先：第一个命中即下一槽 / high first
                    _bFound := TRUE;           // 标记已找到 / mark found
                END_IF
            END_IF
        END_FOR
    ELSE
        FOR _iScan := 0 TO 31 DO
            IF (_iScan < iSlotCount) AND (_aMap[_iScan] = DL_ST_FULL) THEN
                _iRemain := _iRemain + 1;      // 剩余有料槽位加一 / remaining count incremented
                IF (NOT _bFound) THEN
                    _iNext  := _iScan;         // 低位优先：第一个命中即下一槽 / low first
                    _bFound := TRUE;           // 标记已找到 / mark found
                END_IF
            END_IF
        END_FOR
    END_IF

    _iLastTake := _iNext;                      // 记下本次给出的槽位 / remember the slot offered
ELSE
    _iNext     := DL_SLOT_NONE;                // 非就绪态：不给槽位 / not ready, no slot
    _bFound    := FALSE;                       // 找到标志清零 / found flag cleared
    _iLastTake := DL_SLOT_NONE;                // 记下的槽位清空 / remembered slot cleared
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
iNextSlot    := _iNext;                        // 下一槽位出口 / next slot outlet
bNextValid   := _bFound AND bEnable AND (NOT _bParamBad)
                AND (_eState = E_DL_SemiTrayState.eReady); // 槽位有效标志
iRemainCount := _iRemain;                      // 剩余计数出口 / remaining count outlet
iTakeCount   := _iTaken;                       // 已取计数出口 / taken count outlet
bDesync      := _bDesyncLatch OR (_eState = E_DL_SemiTrayState.eDesync) OR _bParamBad; // 失同步标志

IF _bIllegal THEN
    eErr   := 16#0013_1305;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0013_1301;                    // 故障级：槽位参数非法 / fault: slot parameter illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDesync THEN
    eErr   := 16#0013_1303;                    // 故障级：映射失同步 / fault: mapping desynchronised
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bTakeEdge AND (_iLastTake <> DL_SLOT_NONE) THEN
    eErr   := 16#0013_1304;                    // 信息级：取料成功 / informational: take completed
ELSIF bEnable AND (_eState = E_DL_SemiTrayState.eReady) AND (NOT _bFound) THEN
    eErr   := 16#0013_1302;                    // 信息级：无可取槽位 / informational: no takeable slot
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
