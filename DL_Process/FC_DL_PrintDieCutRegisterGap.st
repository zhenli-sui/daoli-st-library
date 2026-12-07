(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintDieCutRegisterGap
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（模切）
 * 功能 (Function)       : 模切套准与废边宽度核算。多列排版时废边 = (卷宽 − 成品宽×列数
 *                         − 列间隙×(列数−1)) / 2，两侧均分。废边过窄会导致模切刀压到
 *                         边缘、排废带拉断；本件同时判套准偏差与废边宽度两类缺陷。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据不干胶模切排废工艺（废边 ≥2 mm）
 *                         与多列排版废边均分惯例；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数与整数运算。
 * 接口约定 (Contract)   : 全部长度 mm；列数为整数。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWebWidthMm  : REAL ｜ 卷料宽度 mm
// [IN   ] rPartWidthMm : REAL ｜ 单件成品宽 mm
// [IN   ] nColumns     : DINT ｜ 排版列数
// [IN   ] rGapMm       : REAL ｜ 列间隙 mm
// [IN   ] rRegErrMm    : REAL ｜ 模切套准偏差 mm
// [IN   ] rRegTolMm    : REAL ｜ 套准允许偏差 mm
// [OUT  ] rTrimMm      : REAL ｜ 单侧废边 mm
// [OUT  ] rUsedMm      : REAL ｜ 占用宽度 mm
// [OUT  ] nLevel       : INT  ｜ 0 合格 1 套准预警 2 套准超差/废边不足
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 单侧废边 mm  : REAL
// 计算口径 / formula: used = W·n + gap·(n−1)；trim = (web − used)/2
// 调用示例 / usage:
//   rT := FC_DL_PrintDieCutRegisterGap(rWebWidthMm := 330.0, rPartWidthMm := 100.0,
//   nColumns := 3, rGapMm := 3.0, rRegErrMm := 0.08, rRegTolMm := 0.15,
//   rTrimMm => rT, rUsedMm => rU, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  10 ms 周期（模切工位同步）
// 运行环境 / env:   IEC 61131-3 标准 ST；列数为 0 时直接判非法，不做除零外推
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintDieCutRegisterGap : REAL
VAR_INPUT
    rWebWidthMm  : REAL;   // 卷宽 [mm] / Web width [mm]
    rPartWidthMm : REAL;   // 成品宽 [mm] / Part width [mm]
    nColumns     : DINT;   // 列数 [pcs] / Columns [pcs]
    rGapMm       : REAL;   // 列间隙 [mm] / Column gap [mm]
    rRegErrMm    : REAL;   // 套准偏差 [mm] / Register error [mm]
    rRegTolMm    : REAL;   // 套准容差 [mm] / Register tolerance [mm]
END_VAR
VAR_OUTPUT
    rTrimMm      : REAL;   // 单侧废边 [mm] / Trim per side [mm]
    rUsedMm      : REAL;   // 占用宽 [mm] / Used width [mm]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAbsReg : REAL;        // 套准偏差绝对值 [mm] / Absolute register error [mm]
    rSpan   : REAL;        // 列数实数化 [pcs] / Columns as real
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;    // 非有限值闸 [-] / Finiteness gate
    DL_TRIM_MIN : REAL := 2.0;  // 最小废边 [mm] / Minimum trim [mm]
END_VAR

FC_DL_PrintDieCutRegisterGap := 0.0;
rTrimMm := 0.0;
rUsedMm := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rWebWidthMm > -DL_BIG AND rWebWidthMm < DL_BIG)
   OR NOT (rPartWidthMm > -DL_BIG AND rPartWidthMm < DL_BIG)
   OR NOT (rGapMm > -DL_BIG AND rGapMm < DL_BIG)
   OR NOT (rRegErrMm > -DL_BIG AND rRegErrMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rWebWidthMm <= 0.0) OR (rPartWidthMm <= 0.0) OR (nColumns <= 0) OR (rGapMm < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRegTolMm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

rSpan := DINT_TO_REAL(nColumns);
rUsedMm := rPartWidthMm * rSpan + rGapMm * (rSpan - 1.0);

// 排版宽超过卷宽：无法生产，直接判非法而不是给出负废边
IF rUsedMm > rWebWidthMm THEN
    bBad := TRUE;
    rTrimMm := 0.0;
    RETURN;
END_IF;

rTrimMm := (rWebWidthMm - rUsedMm) / 2.0;

rAbsReg := rRegErrMm;
IF rAbsReg < 0.0 THEN
    rAbsReg := -rAbsReg;
END_IF;

// 废边不足是硬缺陷（排废会断），优先于套准预警
IF rTrimMm < DL_TRIM_MIN THEN
    nLevel := 2;
ELSIF rAbsReg >= 2.0 * rRegTolMm THEN
    nLevel := 2;
ELSIF rAbsReg >= rRegTolMm THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PrintDieCutRegisterGap := rTrimMm;
END_FUNCTION
