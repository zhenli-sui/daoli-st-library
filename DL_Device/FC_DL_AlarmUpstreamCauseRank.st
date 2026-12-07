(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmUpstreamCauseRank
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   首出根因排序：同时到达的一簇报警里，谁最可能是"因"而不是"果"。
 *   判据三条，权重可审计：
 *     ① 拓扑上游度 hop：沿工艺流向距扰动源越近，越可能是因（越小越优先）；
 *     ② 影响面 fanout：下游被牵连的报警条数越多，越可能是因；
 *     ③ 首出标记：同一扫描窗内最早置位的报警加分。
 *   评分 score = 60/(1+hop) + 2×fanout + (首出 ? 25 : 0)，取最大者。
 *   为什么不用简单"最早一条"：PLC 扫描周期内多条同时到达时时间戳分辨不出先后，
 *   按最早取会把末端"果"报警当根因，操作员顺着它查永远查不到源头。
 *   本件只给排序，不下结论；最终确认仍由人或诊断树完成。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682-2014 第 9 章
 *                         （报警关联与根因分析）、ISA-18.2 首出（first-out）判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；REAL/INT/BOOL
 * 接口约定 (Contract)   : 数组定长 8；hop 取值 0..99（0=扰动源本机）；
 *                         fanout 为下游受影响报警条数 0..999。非法输入返回 bValid=FALSE。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aHop    : ARRAY[0..7] OF INT  ｜ 各报警沿工艺流向的拓扑距离（0=源头）
// [IN ] aFanout : ARRAY[0..7] OF INT ｜ 各报警的下游影响条数
// [IN ] aFirst  : ARRAY[0..7] OF BOOL ｜ 是否本窗首出
// [IN ] nCount  : INT ｜ 有效报警条数 1..8
// [OUT] nTop    : INT  ｜ 根因候选下标（-1 表示无有效项）
// [OUT] rTopScore : REAL｜ 候选得分
// [OUT] nSecond : INT  ｜ 次优下标（供操作员对比，-1 表示无）
// [OUT] bValid  : BOOL ｜ 输入合法
// [RET] 候选下标: INT（= nTop）
// 计算口径 / formula: score = 60.0/(1+hop) + 2.0*fanout + (first ? 25.0 : 0.0)
// 调用示例 / usage:
//   nT := FC_DL_AlarmUpstreamCauseRank(aHop := aH, aFanout := aF, aFirst := aB, nCount := 5,
//           nTop => nTop, rTopScore => rS, nSecond => n2, bValid => bV);
//   // 例：hop=0/fanout=6/首出 → 60 + 12 + 25 = 97；hop=3/fanout=1/非首出 → 15 + 2 = 17
// 扫描周期 / scan:  一批报警到达后（建议 200 ms 聚合窗）调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmUpstreamCauseRank : INT
VAR_INPUT
    aHop    : ARRAY[0..7] OF INT;
    aFanout : ARRAY[0..7] OF INT;
    aFirst  : ARRAY[0..7] OF BOOL;
    nCount  : INT;
END_VAR
VAR_OUTPUT
    nTop      : INT;
    rTopScore : REAL;
    nSecond   : INT;
    bValid    : BOOL;
END_VAR
VAR
    i      : INT;
    r      : REAL;
    rSec   : REAL;
    rHop   : REAL;
    iHop   : INT;
END_VAR

nTop := -1; rTopScore := 0.0; nSecond := -1; bValid := FALSE; rSec := 0.0;

// 段 1｜校验：条数与 hop/fanout 范围（负值说明上游表配错，宁可不排）
IF (nCount < 1) OR (nCount > 8) THEN
    FC_DL_AlarmUpstreamCauseRank := -1;
    RETURN;
END_IF;
FOR i := 0 TO nCount - 1 DO
    IF (aHop[i] < 0) OR (aHop[i] > 99) THEN
        FC_DL_AlarmUpstreamCauseRank := -1;
        RETURN;
    END_IF;
    IF (aFanout[i] < 0) OR (aFanout[i] > 999) THEN
        FC_DL_AlarmUpstreamCauseRank := -1;
        RETURN;
    END_IF;
END_FOR;
bValid := TRUE;

// 段 2｜逐项打分并保持最大/次大（一次遍历，不做排序，O(n)）
FOR i := 0 TO nCount - 1 DO
    iHop := aHop[i];
    rHop := iHop;                       // INT→REAL 显式赋值，不用构造式转换
    r := 60.0 / (1.0 + rHop);
    r := r + 2.0 * aFanout[i];
    IF aFirst[i] THEN
        r := r + 25.0;
    END_IF;

    IF (nTop < 0) OR (r > rTopScore) THEN
        // 原最大降为次大
        IF nTop >= 0 THEN
            nSecond := nTop;
            rSec := rTopScore;
        END_IF;
        nTop := i;
        rTopScore := r;
    ELSIF (nSecond < 0) OR (r > rSec) THEN
        nSecond := i;
        rSec := r;
    END_IF;
END_FOR;

FC_DL_AlarmUpstreamCauseRank := nTop;
END_FUNCTION
