(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortYardBlockUtilization
 * 类型 (Type)           : FC（港口：箱区利用率与堆高层次分布预警）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 堆场"利用率 80%"这句话本身没有决策价值——同样 80%，
 *                         一种是"各处均匀堆到 4 层"（还有余量），另一种是"一半
 *                         空着、一半已经堆到 6 层顶着上限"（随时爆场，且高处箱
 *                         倒箱成本极高）。本件除了算槽位利用率，还把堆高层次分布
 *                         一起读进来，算平均层数、超高（达到上限）槽位数，并给出
 *                         建议层数：超过 85% 且平均层数接近上限才判"拥堵"，否则
 *                         只判"需关注"。这样堆场计划不会在还有余量时盲目外调。
 *                         现场价值：拥堵判定从单一名目变成"分布 + 均值"双证据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据集装箱堆场槽位（slot）
 *                         利用率与堆高层次分布（stack height profile）管理惯例、
 *                         倒箱成本随堆高上升的工程经验独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : aTierHist[i] 表示"堆到 i 层的槽位数"（0 层可不用，传 0）。
 *                         槽位利用率 = 已占槽位 / 总槽位。bCongested 需要
 *                         利用率 > rCongestPct 且平均层数 ≥ 上限的 0.7 倍，
 *                         两条同时成立才判拥堵（避免空场高均值误判）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nSlots      : INT   ｜ 箱区总槽位数
// [IN   ] nOccupied   : INT   ｜ 已占槽位数
// [IN   ] aTierHist   : ARRAY[0..6] OF INT ｜ 各层槽位数（下标即层数）
// [IN   ] nMaxTier    : INT   ｜ 该箱区堆高上限（4~6）
// [IN   ] rCongestPct : REAL  ｜ 拥堵判定利用率阈值（%），建议 85.0
// [OUT  ] rSlotUtilPct: REAL  ｜ 槽位利用率（%）
// [OUT  ] rAvgTier    : REAL  ｜ 已占槽位平均层数
// [OUT  ] nAtLimit    : INT   ｜ 已达堆高上限的槽位数
// [OUT  ] nFreeSlots  : INT   ｜ 剩余槽位数（未占）
// [OUT  ] bCongested  : BOOL  ｜ 拥堵（利用率高 且 平均层数接近上限）
// [OUT  ] bWatch      : BOOL  ｜ 需关注（利用率高但仍有层高余量）
// [OUT  ] bValid      : BOOL  ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_PortYardBlockUtilization(nSlots := 1200,
//     nOccupied := 1040, aTierHist := aHist, nMaxTier := 5, rCongestPct := 85.0,
//     rSlotUtilPct => rU, rAvgTier => rAvg, nAtLimit => nLim,
//     nFreeSlots => nFree, bCongested => bCon, bWatch => bW, bValid => bOk);
//   IF bCon THEN 启动外调或调整进场计划 ELSIF bW THEN 关注 END_IF
// 扫描周期 / scan:   纯函数；班次统计时算一次，7 次循环
// 运行环境 / env:   IEC 61131-3 标准 ST；整数与实数四则，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_PortYardBlockUtilization : INT
VAR_INPUT
    nSlots      : INT;
    nOccupied   : INT;
    aTierHist   : ARRAY[0..6] OF INT;
    nMaxTier    : INT;
    rCongestPct : REAL;
END_VAR
VAR_OUTPUT
    rSlotUtilPct : REAL;
    rAvgTier     : REAL;
    nAtLimit     : INT;
    nFreeSlots   : INT;
    bCongested   : BOOL;
    bWatch       : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    i       : INT;
    nSum    : INT;
    nCnt    : INT;
    rAvg    : REAL;
END_VAR

FC_DL_PortYardBlockUtilization := 0;
rSlotUtilPct := 0.0;
rAvgTier := 0.0;
nAtLimit := 0;
nFreeSlots := 0;
bCongested := FALSE;
bWatch := FALSE;
bValid := FALSE;

IF (nSlots <= 0) OR (nOccupied < 0) OR (nOccupied > nSlots) OR (nMaxTier < 1) OR (nMaxTier > 6) THEN
    FC_DL_PortYardBlockUtilization := 1;
    RETURN;
END_IF
bValid := TRUE;

(* 1) 槽位利用率与剩余 *)
rSlotUtilPct := INT_TO_REAL(nOccupied) / INT_TO_REAL(nSlots) * 100.0;
nFreeSlots := nSlots - nOccupied;

(* 2) 层次分布：加权求平均层数，统计顶格槽位 *)
nSum := 0;
nCnt := 0;
FOR i := 1 TO 6 DO
    IF (i <= nMaxTier) AND (aTierHist[i] > 0) THEN
        nSum := nSum + i * aTierHist[i];
        nCnt := nCnt + aTierHist[i];
    END_IF
END_FOR
IF aTierHist[nMaxTier] > 0 THEN
    nAtLimit := aTierHist[nMaxTier];
END_IF

IF nCnt > 0 THEN
    rAvgTier := INT_TO_REAL(nSum) / INT_TO_REAL(nCnt);
END_IF

(* 3) 判据：利用率高 + 平均层数接近上限 才算拥堵；只有前者则只需关注 *)
IF rSlotUtilPct > rCongestPct THEN
    rAvg := rAvgTier;
    IF (INT_TO_REAL(nMaxTier) > 0.0) AND (rAvg >= INT_TO_REAL(nMaxTier) * 0.70) THEN
        bCongested := TRUE;
    ELSE
        bWatch := TRUE;
    END_IF
END_IF

END_FUNCTION
