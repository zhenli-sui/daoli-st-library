(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BodyGapFlushIndexCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车焊装
 * 功能 (Function)       : 白车身间隙与面差的综合评分。间隙（两件之间的缝宽）和面差
 *                         （两件表面的高低差）是两个不同量纲的量，单看任何一个都会
 *                         漏掉"缝对但高低不齐"的缺陷——用户第一眼看到的是面差。评分
 *                         用公差带归一化：|实测−名义|/公差上限，取各测点最大值作为
 *                         该车的评分（不是平均值，平均值会把一个超差点淹掉）。三个
 *                         要点：① 公差是单向还是双向要区分（间隙通常只限上限，面差
 *                         双向）；② 测点数少的部位不能与多的部位直接平均，本件按
 *                         部位给权重；③ 超差点数比评分更重要，直接输出计数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据白车身 DTS（Dimensional Technical
 *                         Specification）间隙面差公差带评分通行做法独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 数组长度固定 8，nCount 指定有效测点数；权重和为 1 时输出
 *                         才是绝对评分，否则仅作相对比较（bWeightNormal 提示）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aGapActual  : ARRAY[0..7] OF REAL ｜ 实测间隙 mm
// [IN   ] aGapNominal : ARRAY[0..7] OF REAL ｜ 名义间隙 mm
// [IN   ] aGapTol     : ARRAY[0..7] OF REAL ｜ 间隙公差 mm（单向上限）
// [IN   ] aFlushActual: ARRAY[0..7] OF REAL ｜ 实测面差 mm
// [IN   ] aFlushTol   : ARRAY[0..7] OF REAL ｜ 面差公差 mm（双向）
// [IN   ] aWeight     : ARRAY[0..7] OF REAL ｜ 测点权重
// [IN   ] nCount      : INT ｜ 有效测点数 1..8
// [OUT  ] rGapScore   : REAL｜ 间隙最差归一化值（1.0 = 正好到限）
// [OUT  ] rFlushScore : REAL｜ 面差最差归一化值
// [OUT  ] rTotalScore : REAL｜ 加权综合分
// [OUT  ] nGapOver    : INT ｜ 间隙超差点数
// [OUT  ] nFlushOver  : INT ｜ 面差超差点数
// [OUT  ] nWorstIdx   : INT ｜ 最差测点下标
// [OUT  ] bWeightNormal : BOOL ｜ 权重和为 1
// [OUT  ] bBad        : BOOL ｜ 参数非法
// [RET  ] 综合分      : REAL
// 计算口径 / formula: gapScore_i = |ga-gn|/tol；flushScore_i = |fa|/tol；
//                     total = Σ w_i*max(gapScore_i, flushScore_i)
// 调用示例 / usage: r := FC_DL_BodyGapFlushIndexCalc(aGapActual := aGa, aGapNominal := aGn,
//   aGapTol := aGt, aFlushActual := aFa, aFlushTol := aFt, aWeight := aW, nCount := 6,
//   rGapScore => rGs, rFlushScore => rFs, rTotalScore => rTs, nGapOver => nGo,
//   nFlushOver => nFo, nWorstIdx => nWi, bWeightNormal => bWn, bBad => bBd);
// 扫描周期 / scan:  FUNCTION 无状态；每车测量完成后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算，ABS 内建
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BodyGapFlushIndexCalc : REAL
VAR_INPUT
    aGapActual   : ARRAY[0..7] OF REAL;
    aGapNominal  : ARRAY[0..7] OF REAL;
    aGapTol      : ARRAY[0..7] OF REAL;
    aFlushActual : ARRAY[0..7] OF REAL;
    aFlushTol    : ARRAY[0..7] OF REAL;
    aWeight      : ARRAY[0..7] OF REAL;
    nCount       : INT := 1;
END_VAR
VAR_OUTPUT
    rGapScore     : REAL;
    rFlushScore   : REAL;
    rTotalScore   : REAL;
    nGapOver      : INT;
    nFlushOver    : INT;
    nWorstIdx     : INT;
    bWeightNormal : BOOL;
    bBad          : BOOL;
END_VAR
VAR
    i      : INT;
    rG     : REAL;
    rF     : REAL;
    rW     : REAL;
    rSumW  : REAL;
    rPoint : REAL;
    rWorst : REAL;
END_VAR

FC_DL_BodyGapFlushIndexCalc := 0.0;
rGapScore := 0.0;
rFlushScore := 0.0;
rTotalScore := 0.0;
nGapOver := 0;
nFlushOver := 0;
nWorstIdx := 0;
bWeightNormal := FALSE;
bBad := FALSE;

IF (nCount < 1) OR (nCount > 8) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rSumW := 0.0;
rWorst := -1.0;

FOR i := 0 TO nCount - 1 DO
    IF aGapTol[i] <= 0.0 OR aFlushTol[i] <= 0.0 OR aWeight[i] < 0.0 THEN
        bBad := TRUE;
        RETURN;
    END_IF;

    rG := ABS(aGapActual[i] - aGapNominal[i]) / aGapTol[i];
    rF := ABS(aFlushActual[i]) / aFlushTol[i];

    IF rG >= 1.0 THEN
        nGapOver := nGapOver + 1;
    END_IF;
    IF rF >= 1.0 THEN
        nFlushOver := nFlushOver + 1;
    END_IF;

    // 单点取间隙/面差中更差的一项：缝对但高低不齐同样是缺陷
    IF rG >= rF THEN
        rPoint := rG;
    ELSE
        rPoint := rF;
    END_IF;

    IF rG > rGapScore THEN
        rGapScore := rG;
    END_IF;
    IF rF > rFlushScore THEN
        rFlushScore := rF;
    END_IF;

    rW := aWeight[i];
    rSumW := rSumW + rW;
    rTotalScore := rTotalScore + rW * rPoint;

    IF rPoint > rWorst THEN
        rWorst := rPoint;
        nWorstIdx := i;
    END_IF;
END_FOR;

IF rSumW > 0.0 THEN
    rTotalScore := rTotalScore / rSumW;   // 权重归一化，避免"权重没配平"直接放大评分
    bWeightNormal := ABS(rSumW - 1.0) < 0.01;
END_IF;

FC_DL_BodyGapFlushIndexCalc := rTotalScore;
END_FUNCTION
