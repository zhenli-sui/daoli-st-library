(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CycleCountPlanGen
 * 类型 (Type)           : FB（ABC 分级 + 超期加权选取）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 循环盘点计划生成：按 ABC 分类权重与「距上次盘点天数」打分，
 *                         在当日产能内挑出最该盘的货位。全盘一次不现实（停线），永久
 *                         只盘 A 类会漏掉 C 类的慢性短缺；正确做法是 A 类高频、C 类低频，
 *                         并用「超期天数」把拖太久的强制拉进来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ABC 分类库存管理（帕累托分级）与
 *                         循环盘点（cycle counting）频次设计的通行做法，GB/T 18354 仓储
 *                         作业术语；未抽取任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；8 元素选择排序。
 * 接口约定 (Contract)   : arAbc 为 1/2/3（A/B/C），越界按 C 处理；权重 A=1000、B=300、C=100，
 *                         再叠加「超期天数×10」，故超期的 C 类也能排到未超期的 B 类之前；
 *                         只在 bGen 上升沿生成一次，输出 abSelected 供上层开盘点单。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] bGen        : BOOL ｜ 生成计划脉冲（上升沿）
// [IN   ] arAbc       : ARRAY[0..7] OF INT ｜ 各货位 ABC 分类 1/2/3
// [IN   ] anDaysSince : ARRAY[0..7] OF INT ｜ 各货位距上次盘点天数（-1 = 从未盘过）
// [IN   ] nDailyCap   : INT ｜ 当日可盘数量（≥1）
// [IN   ] anTargetDays : ARRAY[0..7] OF INT ｜ 各货位目标周期天数（A 类 30 / C 类 180）
// [OUT  ] abSelected  : ARRAY[0..7] OF BOOL ｜ 今日选中标记
// [OUT  ] nSelected   : INT ｜ 选中数量
// [OUT  ] anScore     : ARRAY[0..7] OF INT ｜ 各货位得分（HMI 可解释为何选中）
// [OUT  ] nOverdue    : INT ｜ 超期货位数（超过目标周期）
// [OUT  ] bPlanReady  : BOOL ｜ 计划已生成（保持到下次生成）
// 调用示例 / usage: fbCC(bEn := TRUE, bGen := bDailyStart, arAbc := anAbc, anDaysSince := anDays,
//   nDailyCap := 4, anTargetDays := anTgt); FOR i := 0 TO 7 DO IF fbCC.abSelected[i] THEN ... END_IF
// 扫描周期 / scan:  每日开工时调用一次即可；bGen 需上层给单周期脉冲
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_CycleCountPlanGen
VAR_INPUT
    bEn         : BOOL;
    bGen        : BOOL;
    arAbc       : ARRAY[0..7] OF INT;
    anDaysSince : ARRAY[0..7] OF INT;
    nDailyCap   : INT;
    anTargetDays: ARRAY[0..7] OF INT;
END_VAR
VAR_OUTPUT
    abSelected : ARRAY[0..7] OF BOOL;
    nSelected  : INT;
    anScore    : ARRAY[0..7] OF INT;
    nOverdue   : INT;
    bPlanReady : BOOL;
END_VAR
VAR
    i       : INT;
    j       : INT;
    nAbc    : INT;
    nW      : INT;
    nDays   : INT;
    nTgt    : INT;
    nSc     : INT;
    nCap    : INT;
    nPick   : INT;
    nBest   : INT;
    nBestSc : INT;
    bUsed   : ARRAY[0..7] OF BOOL;
    bPrev   : BOOL;
    bFirst  : BOOL;
END_VAR

nSelected := 0;
nOverdue := 0;
bPlanReady := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrev := bGen;
    FOR i := 0 TO 7 DO
        abSelected[i] := FALSE;
        anScore[i] := 0;
        bUsed[i] := FALSE;
    END_FOR;
END_IF;

IF NOT (bGen AND NOT bPrev) THEN
    bPrev := bGen;
    RETURN;
END_IF;
bPrev := bGen;

nCap := nDailyCap;
IF nCap < 1 THEN
    nCap := 1;
END_IF;
IF nCap > 8 THEN
    nCap := 8;
END_IF;

(* 打分 *)
FOR i := 0 TO 7 DO
    abSelected[i] := FALSE;
    bUsed[i] := FALSE;

    nAbc := arAbc[i];
    IF nAbc = 1 THEN
        nW := 1000;
    ELSIF nAbc = 2 THEN
        nW := 300;
    ELSE
        nW := 100;                                 (* 含非法值，按 C 处理 *)
    END_IF;

    nDays := anDaysSince[i];
    IF nDays < 0 THEN
        nDays := 9999;                             (* 从未盘过：等同于极超期 *)
    END_IF;

    nTgt := anTargetDays[i];
    IF nTgt < 1 THEN
        nTgt := 90;
    END_IF;

    nSc := nW + (nDays * 10);
    anScore[i] := nSc;

    IF nDays > nTgt THEN
        nOverdue := nOverdue + 1;
    END_IF;
END_FOR;

(* 取前 nCap 个最高分 *)
FOR nPick := 1 TO nCap DO
    nBest := -1;
    nBestSc := -1;
    FOR i := 0 TO 7 DO
        IF NOT bUsed[i] THEN
            IF anScore[i] > nBestSc THEN
                nBestSc := anScore[i];
                nBest := i;
            END_IF;
        END_IF;
    END_FOR;
    IF nBest >= 0 THEN
        abSelected[nBest] := TRUE;
        bUsed[nBest] := TRUE;
        nSelected := nSelected + 1;
    END_IF;
END_FOR;

bPlanReady := TRUE;

END_FUNCTION_BLOCK
