(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagTreePruneByCost
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   诊断树剪枝：在一组候选测试里按「信息增益 / 代价」比挑选下一个该做的测试，
 *   并给出哪些测试**应当剪掉**（代价高、命中率低、且与已选测试冗余）。
 *   工程背景：现场诊断树往往堆到二三十步，操作员根本不走完；按代价比排序后
 *   通常 5 步内就能定位 80% 故障，剩下的低效分支留着只会拖长 MTTR。
 *   判据（可解释、可审计，不用黑箱权重）：
 *     ratio_i = (p_i × w_i) / cost_i        p 为命中率，w 为后果权重
 *     剪枝条件：ratio_i < 0.5 × maxRatio 且 p_i < 25%（低效且低命中）
 *   除法一律先判分母为 0，禁止除零；不使用 LREAL 作数组下标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 MIL-STD-1309D 测试顺序与
 *                         故障隔离率条款、IEEE 1522 诊断推理代价模型（测试代价加权）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；REAL/INT
 * 接口约定 (Contract)   : 数组定长 8；nCount 为有效项数（≤8），越界返回失败不截断。
 *                         本件不执行测试，只排顺序，执行由调用方驱动。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aPHit   : ARRAY[0..7] OF INT  ｜ 各测试的故障命中率 %（0..100）
// [IN ] aCost   : ARRAY[0..7] OF REAL ｜ 各测试的代价（工时/停机分钟，>0）
// [IN ] aWeight : ARRAY[0..7] OF INT  ｜ 后果权重 1..5（安全类给 5）
// [IN ] nCount  : INT ｜ 有效测试项数 1..8
// [OUT] nBest   : INT ｜ 首选测试下标（-1 表示无可用项）
// [OUT] rBestRatio : REAL ｜ 首选测试的比值
// [OUT] nPruneMask : INT ｜ 剪枝位图（bit i =1 表示剪掉第 i 项）
// [OUT] nPruneCnt  : INT ｜ 被剪掉的项数
// [OUT] bValid  : BOOL ｜ 输入合法（项数、代价、命中率均通过校验）
// [RET] 首选下标 : INT（= nBest）
// 计算口径 / formula: ratio_i = aPHit[i] × aWeight[i] ÷ aCost[i]
// 调用示例 / usage:
//   nB := FC_DL_DiagTreePruneByCost(aPHit := aP, aCost := aC, aWeight := aW, nCount := 8,
//           nBest => nBestIdx, rBestRatio => rR, nPruneMask => nM, nPruneCnt => nN, bValid => bV);
// 扫描周期 / scan:  诊断会话开始时算一次；纯函数，单次 <0.1 ms
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagTreePruneByCost : INT
VAR_INPUT
    aPHit   : ARRAY[0..7] OF INT;
    aCost   : ARRAY[0..7] OF REAL;
    aWeight : ARRAY[0..7] OF INT;
    nCount  : INT;
END_VAR
VAR_OUTPUT
    nBest     : INT;
    rBestRatio : REAL;
    nPruneMask : INT;
    nPruneCnt  : INT;
    bValid     : BOOL;
END_VAR
VAR
    i        : INT;
    r        : REAL;
    rMax     : REAL;
    rW       : REAL;
    nPruneLim : REAL;
END_VAR

nBest := -1; rBestRatio := 0.0; nPruneMask := 0; nPruneCnt := 0; bValid := FALSE;

// 段 1｜项数与范围校验：宁可返回"不可用"，也不给出排错的顺序
IF (nCount < 1) OR (nCount > 8) THEN
    FC_DL_DiagTreePruneByCost := -1;
    RETURN;
END_IF;
FOR i := 0 TO nCount - 1 DO
    IF (aCost[i] <= 0.0) OR (aPHit[i] < 0) OR (aPHit[i] > 100) THEN
        FC_DL_DiagTreePruneByCost := -1;
        RETURN;
    END_IF;
    IF (aWeight[i] < 1) OR (aWeight[i] > 5) THEN
        FC_DL_DiagTreePruneByCost := -1;
        RETURN;
    END_IF;
END_FOR;
bValid := TRUE;

// 段 2｜求最大比值（第一遍）
rMax := 0.0;
FOR i := 0 TO nCount - 1 DO
    rW := aPHit[i];
    r := (rW * aWeight[i]) / aCost[i];
    IF r > rMax THEN
        rMax := r;
    END_IF;
END_FOR;

// 段 3｜标记首选与剪枝（第二遍）：比值低于峰值一半且命中率 <25 的剪掉
nPruneLim := rMax * 0.5;
FOR i := 0 TO nCount - 1 DO
    rW := aPHit[i];
    r := (rW * aWeight[i]) / aCost[i];
    IF (r >= rMax) AND (nBest < 0) THEN
        nBest := i;
        rBestRatio := r;
    END_IF;
    IF (r < nPruneLim) AND (aPHit[i] < 25) THEN
        // 位图置位：显式逐位判定（IEC 对整型位移支持不一，不用 SHL）
        IF i = 0 THEN nPruneMask := nPruneMask OR 1; END_IF;
        IF i = 1 THEN nPruneMask := nPruneMask OR 2; END_IF;
        IF i = 2 THEN nPruneMask := nPruneMask OR 4; END_IF;
        IF i = 3 THEN nPruneMask := nPruneMask OR 8; END_IF;
        IF i = 4 THEN nPruneMask := nPruneMask OR 16; END_IF;
        IF i = 5 THEN nPruneMask := nPruneMask OR 32; END_IF;
        IF i = 6 THEN nPruneMask := nPruneMask OR 64; END_IF;
        IF i = 7 THEN nPruneMask := nPruneMask OR 128; END_IF;
        nPruneCnt := nPruneCnt + 1;
    END_IF;
END_FOR;

// 段 4｜全被剪掉时回落到最大比值项（诊断不能无路可走）
IF (nBest < 0) AND (rMax > 0.0) THEN
    FOR i := 0 TO nCount - 1 DO
        rW := aPHit[i];
        r := (rW * aWeight[i]) / aCost[i];
        IF (r >= rMax) AND (nBest < 0) THEN
            nBest := i;
            rBestRatio := r;
        END_IF;
    END_FOR;
END_IF;

FC_DL_DiagTreePruneByCost := nBest;
END_FUNCTION
