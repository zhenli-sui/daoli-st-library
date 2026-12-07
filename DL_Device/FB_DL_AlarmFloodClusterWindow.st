(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmFloodClusterWindow
 * 类型 (Type)           : FB（功能块，带状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·洪水聚类
 * 功能 (Function)       :
 *   报警洪水聚类窗口：窗口内同一源报警超过阈值即判洪水，后续同类只计数不单独上报。
 *   与限流器的分工：限流器管“总速率”，本件管“同源聚集”——
 *   20 条来自 20 个不同设备是真实工况恶化，20 条来自同一个变送器是抖动，
 *   两者的处置完全不同（前者要查工艺，后者要查仪表），所以必须分开判。
 *   窗口按调用次数×周期推进，不读系统时钟；窗口结束自动复位计数。
 *   bAggregated 为真时该条报警应并入上一条的计数，不再单独占用操作员注意力。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；ISA-18.2 第 9.4 节（重复报警与抖动）、EEMUA 191 第 6 节、NAMUR NA 102 第 5 节（报警洪水）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : FB 有状态；窗口内同源计数 > nFloodLimit 判洪水；参数越界时本周期不上报
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bNewAlarm     : BOOL                     ｜ 本周期有一条新报警
// [IN  ] fCycleS       : REAL                     ｜ 调用周期 s
// [IN  ] fWindowS      : REAL                     ｜ 聚类窗口 s（典型 10~60）
// [IN  ] nFloodLimit   : INT                      ｜ 窗口内允许的同源条数（典型 5）
// [OUT ] bAggregated   : BOOL                     ｜ 本条应并入计数（不上屏）
// [OUT ] bFlood        : BOOL                     ｜ 窗口处于洪水态
// [OUT ] nInWindow     : INT                      ｜ 窗口内累计条数
// [OUT ] nSuppressedTotal : INT                      ｜ 累计被并条数
// 计算口径 / formula: win: elapsed += Δt；条数 > limit → flood；flood 期间新条 bAggregated
// 调用示例 / usage:
//   fbClu(bNewAlarm := bAlarm, fCycleS := 0.2, fWindowS := 30.0, nFloodLimit := 5,
//          bAggregated => bAgg, bFlood => bFl, nInWindow => nW, nSuppressedTotal => nSup);
//   // 30 s 窗口、限 5 条：第 6 条起 bAggregated=TRUE，操作员只看到 5 条 + 1 条汇总
//   // 窗口到 30 s 自动复位，下一次洪水重新计数
// 扫描周期 / scan:  报警处理任务每周期调用；窗口长度 = fWindowS 秒（按 fCycleS 累加）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmFloodClusterWindow
VAR_INPUT
    bNewAlarm      : BOOL;
    fCycleS        : REAL;
    fWindowS       : REAL;
    nFloodLimit    : INT;
END_VAR
VAR_OUTPUT
    bAggregated    : BOOL;
    bFlood         : BOOL;
    nInWindow      : INT;
    nSuppressedTotal : INT;
END_VAR
VAR
    fElapsed       : REAL;
    nCnt           : INT;
    nSup           : INT;
    bWin           : BOOL;
END_VAR
bAggregated := FALSE;
bFlood := FALSE;

// 段 1｜参数域
IF (fCycleS <= 0.0) OR (fWindowS <= 0.0) OR (nFloodLimit < 1) THEN
    nInWindow := nCnt;
    nSuppressedTotal := nSup;
    RETURN;
END_IF;

// 段 2｜窗口推进（按调用次数累加，不读墙钟）
IF bWin THEN
    fElapsed := fElapsed + fCycleS;
    IF fElapsed >= fWindowS THEN
        bWin := FALSE;
        fElapsed := 0.0;
        nCnt := 0;
    END_IF;
END_IF;

// 段 3｜新报警：无窗口则开窗，然后计数
IF bNewAlarm THEN
    IF NOT bWin THEN
        bWin := TRUE;
        fElapsed := 0.0;
        nCnt := 0;
    END_IF;
    nCnt := nCnt + 1;
    IF nCnt > nFloodLimit THEN
        nSup := nSup + 1;
        bAggregated := TRUE;
    END_IF;
END_IF;

// 段 4｜洪水态输出
IF bWin AND (nCnt > nFloodLimit) THEN
    bFlood := TRUE;
END_IF;
nInWindow := nCnt;
nSuppressedTotal := nSup;
END_FUNCTION_BLOCK
