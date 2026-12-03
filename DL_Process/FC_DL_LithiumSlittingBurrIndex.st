(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumSlittingBurrIndex
 * 类型 (Type)           : FC（锂电分切：毛刺高度分布与分级判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 分切毛刺是内短路的第一诱因。判毛刺不能只看最大值
 *                         （单点异常属刀口崩缺，应换刀而非调参数），也不能只
 *                         看均值（少数超标点会被平均掉）。本件用"超标点计数
 *                         + P95 分位 + 均值"三指标合成，按 GB/T 24533 常见
 *                         分级给出 A/B/C 等级，并区分"整体偏大"与"个别崩缺"
 *                         两种处理方向。
 *                         现场价值：把毛刺判定从"抽检看一眼"变成可追溯分级，
 *                         并直接指向换刀或调刀两种动作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据分切毛刺评价（超标计数 +
 *                         高分位）与 GB/T 24533 极片边缘质量要求独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 毛刺高度 µm；样本 3~32 个。P95 用升序排序后取
 *                         index = TRUNC((n−1)×0.95) 的元素（偏保守取低位）。
 *                         分级：P95 ≤ rLimitA → A；≤ rLimitB → B；否则 C。
 *                         若超标点数 ≤2 且 P95 达标，判"个别崩缺"（换刀）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aBurrUm : ARRAY[0..31] OF REAL ｜ 毛刺高度样本（µm）
// [IN   ] nCount  : INT  ｜ 有效样本数 3~32
// [IN   ] rLimitA : REAL ｜ A 级 P95 上限（µm），建议 8.0
// [IN   ] rLimitB : REAL ｜ B 级 P95 上限（µm），建议 12.0
// [OUT  ] rAvg    : REAL ｜ 均值（µm）
// [OUT  ] rP95    : REAL ｜ P95 分位（µm）
// [OUT  ] rMax    : REAL ｜ 最大值（µm）
// [OUT  ] nOver   : INT  ｜ 超过 rLimitA 的样本数
// [OUT  ] nGrade  : INT  ｜ 1=A 2=B 3=C
// [OUT  ] nCause  : INT  ｜ 1=整体偏大（调刀/换刀） 2=个别崩缺（换刀）
// [OUT  ] bValid  : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_LithiumSlittingBurrIndex(aBurrUm := aBurr,
//     nCount := 16, rLimitA := 8.0, rLimitB := 12.0, rAvg => rA, rP95 => rP,
//     rMax => rM, nOver => nOv, nGrade => nG, nCause => nC, bValid => bOk);
// 扫描周期 / scan:   纯函数；每次分切抽检（每卷或每 500m）调用一次；
//                    32 点插入排序约 500 次比较，任意周期可承受
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumSlittingBurrIndex : INT
VAR_INPUT
    aBurrUm : ARRAY[0..31] OF REAL;
    nCount  : INT;
    rLimitA : REAL;
    rLimitB : REAL;
END_VAR
VAR_OUTPUT
    rAvg   : REAL;
    rP95   : REAL;
    rMax   : REAL;
    nOver  : INT;
    nGrade : INT;
    nCause : INT;
    bValid : BOOL;
END_VAR
VAR
    aSort : ARRAY[0..31] OF REAL;
    i     : INT;
    j     : INT;
    rT    : REAL;
    rSum  : REAL;
    nIdx  : INT;
END_VAR

FC_DL_LithiumSlittingBurrIndex := 0;
rAvg := 0.0;
rP95 := 0.0;
rMax := 0.0;
nOver := 0;
nGrade := 3;
nCause := 1;
bValid := FALSE;

IF (nCount >= 3) AND (nCount <= 32) AND (rLimitA > 0.0) AND (rLimitB > rLimitA) THEN

    (* 1) 拷贝 + 插入排序（升序），同时求均值与最大值 *)
    rSum := 0.0;
    rMax := 0.0;
    FOR i := 0 TO nCount - 1 DO
        aSort[i] := aBurrUm[i];
        rSum := rSum + aBurrUm[i];
        IF aBurrUm[i] > rMax THEN
            rMax := aBurrUm[i];
        END_IF
        IF aBurrUm[i] > rLimitA THEN
            nOver := nOver + 1;
        END_IF
    END_FOR
    rAvg := rSum / INT_TO_REAL(nCount);

    FOR i := 1 TO nCount - 1 DO
        rT := aSort[i];
        j := i - 1;
        WHILE (j >= 0) AND (aSort[j] > rT) DO
            aSort[j + 1] := aSort[j];
            j := j - 1;
        END_WHILE
        aSort[j + 1] := rT;
    END_FOR

    (* 2) P95：保守取低位，避免样本少时被单点抬高 *)
    nIdx := TRUNC(INT_TO_REAL(nCount - 1) * 0.95);
    IF nIdx < 0 THEN
        nIdx := 0;
    END_IF
    IF nIdx > nCount - 1 THEN
        nIdx := nCount - 1;
    END_IF
    rP95 := aSort[nIdx];

    (* 3) 分级与归因 *)
    IF rP95 <= rLimitA THEN
        nGrade := 1;
    ELSIF rP95 <= rLimitB THEN
        nGrade := 2;
    ELSE
        nGrade := 3;
    END_IF

    IF (nOver <= 2) AND (rP95 <= rLimitB) AND (rMax > rLimitB) THEN
        nCause := 2;
    ELSE
        nCause := 1;
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_LithiumSlittingBurrIndex := 1;
END_IF

END_FUNCTION
