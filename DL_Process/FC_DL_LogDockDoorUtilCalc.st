(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogDockDoorUtilCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   月台门占用率计算与瓶颈判定。
 *   占用率 = 占用时长 / 可用时长；超过 85% 即无缓冲，任何延误都会排队。
 *   输出占用率与建议门数（按目标占用率反算），供排班与扩建决策。
 *   注意：占用率低但排队多，说明是装卸效率问题而非门数问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据月台门（dock door）利用率与排队论 M/M/c 容量规划惯例（目标占用 ≤85%）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 占用 0..1440 min；可用 1..1440 min；门数 1..100；目标 50..95 %
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rOccupiedMin       : REAL   ｜ 门占用总时长 min
// [IN  ] rAvailableMin      : REAL   ｜ 可用总时长 min
// [IN  ] nDoors             : INT    ｜ 月台门数
// [IN  ] rTargetPct         : REAL   ｜ 目标占用率 %
// [OUT ] rUtilPct           : REAL   ｜ 占用率 %
// [OUT ] nDoorsNeeded       : INT    ｜ 达到目标所需门数
// [OUT ] bBottleneck        : BOOL   ｜ 存在瓶颈（>85%）
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: util = occupied/(doors*available)*100；needed = ceil(occupied/(available*target))
// 调用示例 / usage:
//   bOk := FC_DL_LogDockDoorUtilCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogDockDoorUtilCalc : BOOL
VAR_INPUT
    rOccupiedMin   : REAL   ;  // 门占用总时长 min
    rAvailableMin  : REAL   ;  // 可用总时长 min
    nDoors         : INT    ;  // 月台门数
    rTargetPct     : REAL   ;  // 目标占用率 %

END_VAR
VAR_OUTPUT
    rUtilPct       : REAL   ;  // 占用率 %
    nDoorsNeeded   : INT    ;  // 达到目标所需门数
    bBottleneck    : BOOL   ;  // 存在瓶颈（>85%）
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rPerDoor       : REAL   ;  // 单门占用率
END_VAR
VAR CONSTANT
    DL_BOTTLENECK        : REAL   := 85.0       ;  // 瓶颈阈值 %
    DL_PCT               : REAL   := 100.0      ;  // 百分比满值

END_VAR
    bOk := FALSE;
    rUtilPct := 0.0;
    nDoorsNeeded := 0;
    bBottleneck := FALSE;

    IF (rOccupiedMin < 0.0) OR (rOccupiedMin > 1440.0) THEN
        RETURN;
    END_IF;
    IF (rAvailableMin <= 0.0) OR (rAvailableMin > 1440.0) THEN
        RETURN;
    END_IF;
    IF (nDoors < 1) OR (nDoors > 100) THEN
        RETURN;
    END_IF;
    IF (rTargetPct < 50.0) OR (rTargetPct > 95.0) THEN
        RETURN;
    END_IF;

    // 单门占用率 = 占用时长 / (门数 × 单门可用时长)
    rPerDoor := rOccupiedMin / (INT_TO_REAL(nDoors) * rAvailableMin);
    rUtilPct := rPerDoor * DL_PCT;

    // 反算目标占用率下需要的门数，向上取整
    nDoorsNeeded := REAL_TO_INT(rOccupiedMin / (rAvailableMin * rTargetPct / DL_PCT));
    IF DINT_TO_REAL(INT_TO_DINT(nDoorsNeeded)) * rAvailableMin * rTargetPct / DL_PCT < rOccupiedMin THEN
        nDoorsNeeded := nDoorsNeeded + 1;
    END_IF;
    IF nDoorsNeeded < 1 THEN
        nDoorsNeeded := 1;
    END_IF;

    // 瓶颈：超过 85% 无缓冲
    IF rUtilPct > DL_BOTTLENECK THEN
        bBottleneck := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_LogDockDoorUtilCalc := bOk;
END_FUNCTION
