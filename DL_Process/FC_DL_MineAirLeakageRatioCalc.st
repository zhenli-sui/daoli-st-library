(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineAirLeakageRatioCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下通风
 * 功能 (Function)       :
 *   矿井漏风率与有效风量率计算，并给出漏风等级判定。
 *   ① 常见错误是把「有效风量 ÷ 风机风量」当漏风率——两者互补，用反了会把
 *      85% 的有效风量率报成 85% 漏风，全矿立刻"停机整改"；
 *   ② 有效风量必须按「用风地点实测风量之和」，不能取回风大巷风量（后者
 *      含已漏掉的部分，会算出漏风率为 0 的假结论）；
 *   ③ 漏风率有外部与内部之分：外部漏风（地表风机与井筒之间）规程限 5%，
 *      内部漏风（井下采空区、密闭）限 15%，两者口径不可混报，本件分开输出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《煤矿安全规程》(2016)
 *                         第 140 条（外部漏风率）与第 141 条（有效风量率）；
 *                         MT/T 1152 第 5 章（风量测定与漏风计算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 三个风量同单位（m³/min），比值无量纲
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rFanAir     : REAL ｜ 风机风量（地面主扇排风）m³/min
// [IN ] rShaftAir   : REAL ｜ 入井总风量 m³/min
// [IN ] rUsefulAir  : REAL ｜ 各用风地点实测风量之和 m³/min
// [OUT] rLeakTotal  : REAL ｜ 总漏风率 % = (风机−有效)/风机
// [OUT] rLeakExtern : REAL ｜ 外部漏风率 % = (风机−入井)/风机
// [OUT] rLeakIntern : REAL ｜ 内部漏风率 % = (入井−有效)/入井
// [OUT] rUsefulRate : REAL ｜ 有效风量率 % = 有效/风机
// [OUT] nGrade      : INT  ｜ 0 合格 / 1 内部漏风超限 / 2 外部漏风超限 / 3 双超
// [OUT] bBad        : BOOL ｜ 入参非法（含有效 > 入井 的逻辑矛盾）
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: 见上，分母各不相同，严禁互换
// 调用示例 / usage:
//   bOk := FC_DL_MineAirLeakageRatioCalc(rFanAir := 4200.0, rShaftAir := 4050.0,
//            rUsefulAir := 3400.0, rLeakTotal => rLt, rLeakExtern => rLe,
//            rLeakIntern => rLi, rUsefulRate => rUr, nGrade => nG, bBad => bB);
// 扫描周期 / scan:  每班测风后调用一次（人工测风或在线风量计）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineAirLeakageRatioCalc : BOOL
VAR_INPUT
    rFanAir    : REAL;   // 风机风量 / Fan airflow
    rShaftAir  : REAL;   // 入井风量 / Shaft intake
    rUsefulAir : REAL;   // 有效风量 / Useful airflow
END_VAR
VAR_OUTPUT
    rLeakTotal  : REAL;   // 总漏风率 / Total leakage
    rLeakExtern : REAL;   // 外部漏风率 / External leakage
    rLeakIntern : REAL;   // 内部漏风率 / Internal leakage
    rUsefulRate : REAL;   // 有效风量率 / Useful air ratio
    nGrade      : INT;    // 等级 / Grade
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_EXT_LIMIT : REAL := 5.0;    // 外部漏风上限 %
    DL_INT_LIMIT : REAL := 15.0;   // 内部漏风上限 %
END_VAR

FC_DL_MineAirLeakageRatioCalc := FALSE;
rLeakTotal := 0.0; rLeakExtern := 0.0; rLeakIntern := 0.0; rUsefulRate := 0.0;
nGrade := 0; bBad := FALSE;

// 段 1｜入参校验：风量为正，且有效 ≤ 入井 ≤ 风机（否则量测或标签错）
IF (rFanAir <= 0.0) OR (rShaftAir <= 0.0) OR (rUsefulAir < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rUsefulAir > rShaftAir) OR (rShaftAir > rFanAir) THEN
    bBad := TRUE;   // 逻辑矛盾，先查测点，不要出数
    RETURN;
END_IF;

// 段 2｜三个比值，分母各不相同
rLeakTotal := (rFanAir - rUsefulAir) * 100.0 / rFanAir;
rLeakExtern := (rFanAir - rShaftAir) * 100.0 / rFanAir;
rLeakIntern := (rShaftAir - rUsefulAir) * 100.0 / rShaftAir;

// 段 3｜有效风量率（与总漏风率互补，不是同一个数）
rUsefulRate := rUsefulAir * 100.0 / rFanAir;

// 段 4｜分级
nGrade := 0;
IF rLeakExtern > DL_EXT_LIMIT THEN
    nGrade := nGrade + 2;
END_IF;
IF rLeakIntern > DL_INT_LIMIT THEN
    nGrade := nGrade + 1;
END_IF;

FC_DL_MineAirLeakageRatioCalc := TRUE;
END_FUNCTION
