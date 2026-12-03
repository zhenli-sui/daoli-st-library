(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumEdgeBeadIndex
 * 类型 (Type)           : FC（锂电涂布：厚边（edge bead）指数判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 模头涂布在两侧边缘因表面张力与干燥收缩形成"厚边"，
 *                         厚边过大会导致卷绕鼓边、分切掉料、以及辊压后边缘
 *                         过压。判定不能用全幅最大值（中心也可能偏厚），必须
 *                         把"两侧边缘均值"与"中心区均值"比。本件按沿宽度
 *                         多点测厚数据，分别取左缘、中心、右缘三段均值，输出
 *                         左右厚边指数与等级，并指出更严重的一侧。
 *                         现场价值：把"边缘看着厚"量化成分级判据，可直接接
 *                         模头唇口微调与切边量决策。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据涂布流体力学边缘效应
 *                         （表面张力驱动的边缘增厚）与 GB/T 24533 外观要求
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 测厚点按沿宽度顺序排列（0 = 操作侧边缘）；边缘段
 *                         取每侧 rEdgePts 点，中心段取剩余中间点。指数 =
 *                         (边缘均值 − 中心均值) / 中心均值 × 100%。
 *                         等级：<3% A、3~6% B、>6% C。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aThkUm   : ARRAY[0..31] OF REAL ｜ 沿宽度测厚（µm）
// [IN   ] nPts     : INT  ｜ 有效测点数 5~32
// [IN   ] nEdgePts : INT  ｜ 每侧边缘取样点数，建议 2~3
// [OUT  ] rCenterAvg : REAL ｜ 中心段平均厚度（µm）
// [OUT  ] rLeftAvg   : REAL ｜ 操作侧边缘平均厚度（µm）
// [OUT  ] rRightAvg  : REAL ｜ 传动侧边缘平均厚度（µm）
// [OUT  ] rIndexL    : REAL ｜ 左侧厚边指数（%）
// [OUT  ] rIndexR    : REAL ｜ 右侧厚边指数（%）
// [OUT  ] rIndexMax  : REAL ｜ 两侧较大者（%）
// [OUT  ] nGrade     : INT  ｜ 1=A(<3%) 2=B(3~6%) 3=C(>6%)
// [OUT  ] nWorseSide : INT  ｜ 1=左 2=右 0=相当
// [OUT  ] bValid     : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_LithiumEdgeBeadIndex(aThkUm := aThk, nPts := 24,
//     nEdgePts := 2, rCenterAvg => rC, rLeftAvg => rL, rRightAvg => rR,
//     rIndexL => rIL, rIndexR => rIR, rIndexMax => rIM, nGrade => nG,
//     nWorseSide => nS, bValid => bOk);
//   IF bOk AND (nG >= 3) THEN 报"厚边超标，检查模头唇口与切边量" END_IF
// 扫描周期 / scan:   纯函数；随测厚仪扫描周期（10~60s 一次全幅）调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumEdgeBeadIndex : INT
VAR_INPUT
    aThkUm   : ARRAY[0..31] OF REAL;
    nPts     : INT;
    nEdgePts : INT;
END_VAR
VAR_OUTPUT
    rCenterAvg : REAL;
    rLeftAvg   : REAL;
    rRightAvg  : REAL;
    rIndexL    : REAL;
    rIndexR    : REAL;
    rIndexMax  : REAL;
    nGrade     : INT;
    nWorseSide : INT;
    bValid     : BOOL;
END_VAR
VAR
    i        : INT;
    nCenterFrom : INT;
    nCenterTo   : INT;
    rSumL    : REAL;
    rSumR    : REAL;
    rSumC    : REAL;
    nCntC    : INT;
    nE       : INT;
END_VAR

FC_DL_LithiumEdgeBeadIndex := 0;
rCenterAvg := 0.0;
rLeftAvg := 0.0;
rRightAvg := 0.0;
rIndexL := 0.0;
rIndexR := 0.0;
rIndexMax := 0.0;
nGrade := 3;
nWorseSide := 0;
bValid := FALSE;

nE := nEdgePts;
IF nE < 1 THEN
    nE := 1;
END_IF

(* 中心段至少留 1 点：nPts 必须 > 2×nEdgePts *)
IF (nPts >= 5) AND (nPts <= 32) AND ((nPts - 2 * nE) >= 1) THEN

    rSumL := 0.0;
    rSumR := 0.0;
    FOR i := 0 TO nE - 1 DO
        rSumL := rSumL + aThkUm[i];
        rSumR := rSumR + aThkUm[nPts - 1 - i];
    END_FOR
    rLeftAvg := rSumL / INT_TO_REAL(nE);
    rRightAvg := rSumR / INT_TO_REAL(nE);

    nCenterFrom := nE;
    nCenterTo := nPts - 1 - nE;
    rSumC := 0.0;
    nCntC := 0;
    FOR i := nCenterFrom TO nCenterTo DO
        rSumC := rSumC + aThkUm[i];
        nCntC := nCntC + 1;
    END_FOR

    IF nCntC > 0 THEN
        rCenterAvg := rSumC / INT_TO_REAL(nCntC);
    END_IF

    IF rCenterAvg > 1.0 THEN
        bValid := TRUE;
        rIndexL := (rLeftAvg - rCenterAvg) / rCenterAvg * 100.0;
        rIndexR := (rRightAvg - rCenterAvg) / rCenterAvg * 100.0;

        IF rIndexL >= rIndexR THEN
            rIndexMax := rIndexL;
            nWorseSide := 1;
        ELSE
            rIndexMax := rIndexR;
            nWorseSide := 2;
        END_IF
        IF ABS(rIndexL - rIndexR) < 0.5 THEN
            nWorseSide := 0;
        END_IF

        IF rIndexMax < 3.0 THEN
            nGrade := 1;
        ELSIF rIndexMax <= 6.0 THEN
            nGrade := 2;
        ELSE
            nGrade := 3;
        END_IF
    END_IF
ELSE
    FC_DL_LithiumEdgeBeadIndex := 1;
END_IF

END_FUNCTION
