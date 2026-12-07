(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumCaseClearanceCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 入壳）
 * 功能 (Function)       : 卷芯（jelly roll）与硬壳（铝壳/钢壳）的入壳间隙核算。
 *                         间隙是个"两头都不能错"的量：太小装不进去，装配时强压
 *                         会挤伤隔膜或使卷芯变形，化成时局部压力过大导致析锂；
 *                         太大则卷芯在壳内晃动，循环中反复冲击极耳焊缝，最终
 *                         极耳断裂或内阻突增。所以给的是窗口而不是单侧下限。
 *                         最容易被忽略的是"厚度方向"：多数人只核算宽度，因为
 *                         宽度肉眼可见；但卷芯厚度方向有卷绕蓬松度与压实反弹，
 *                         化成后还会再胀 1~3%，装配时的"刚好"在化成后就成了过盈，
 *                         壳体鼓胀。故本件的厚度间隙下限比宽度更严，并在注释里
 *                         标明该下限已含化成膨胀余量，若调用方传入的是化成前
 *                         间隙，需自行加大。
 *                         间隙按"单侧"报（总差值除以 2），与产线塞尺测量的
 *                         口径一致；报总差值会让操作员把 0.2 mm 的塞尺值当成
 *                         合格，而实际单侧只有 0.1 mm。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》
 *                         入壳与卷芯匹配章、GB 38031 振动与挤压试验（卷芯窜动）；
 *                         厚度方向含膨胀余量的双窗口为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 尺寸 mm，间隙为单侧 mm。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCaseInnerWidthMm : REAL ｜ 壳体内宽 mm
// [IN   ] rCellWidthMm     : REAL ｜ 卷芯宽度 mm
// [IN   ] rCaseInnerThickMm: REAL ｜ 壳体内厚 mm
// [IN   ] rCellThickMm     : REAL ｜ 卷芯厚度 mm（含化成前）
// [IN   ] rMinClearWidthMm : REAL ｜ 宽度单侧最小间隙 mm
// [IN   ] rMinClearThickMm : REAL ｜ 厚度单侧最小间隙 mm（含膨胀余量）
// [IN   ] rMaxClearMm      : REAL ｜ 单侧最大间隙 mm（防窜动）
// [OUT  ] rClearWidthMm   : REAL ｜ 宽度单侧间隙 mm
// [OUT  ] rClearThickMm   : REAL ｜ 厚度单侧间隙 mm
// [OUT  ] rMinClearMm     : REAL ｜ 两方向较小间隙 mm
// [OUT  ] nLevel          : INT  ｜ 0 合格 1 间隙偏大 2 过盈/不足或入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 最小间隙 mm     : REAL ｜ 非法时返回 -999
// 计算口径 / formula:
//   间隙单侧 = (壳内尺寸 − 卷芯尺寸)/2，负值即过盈
//   任一方向低于对应下限判 2 级；大于最大间隙判 1 级（窜动）
// 调用示例 / usage:
//   rC := FC_DL_LithiumCaseClearanceCalc(rCaseInnerWidthMm := 93.6, rCellWidthMm := 92.8,
//           rCaseInnerThickMm := 14.2, rCellThickMm := 13.4, rMinClearWidthMm := 0.25,
//           rMinClearThickMm := 0.30, rMaxClearMm := 0.90, rClearWidthMm => rCw,
//           rClearThickMm => rCt, rMinClearMm => rMc, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（首件与换型核对；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，无浮点特殊值依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumCaseClearanceCalc : REAL
VAR_INPUT
    rCaseInnerWidthMm  : REAL;   // 壳内宽 [mm] / Case inner width [mm]
    rCellWidthMm       : REAL;   // 卷芯宽 [mm] / Cell width [mm]
    rCaseInnerThickMm  : REAL;   // 壳内厚 [mm] / Case inner thickness [mm]
    rCellThickMm       : REAL;   // 卷芯厚 [mm] / Cell thickness [mm]
    rMinClearWidthMm   : REAL;   // 宽度最小间隙 [mm] / Min width clearance [mm]
    rMinClearThickMm   : REAL;   // 厚度最小间隙 [mm] / Min thickness clearance [mm]
    rMaxClearMm        : REAL;   // 最大间隙 [mm] / Max clearance [mm]
END_VAR
VAR_OUTPUT
    rClearWidthMm : REAL;   // 宽度间隙 [mm] / Width clearance [mm]
    rClearThickMm : REAL;   // 厚度间隙 [mm] / Thickness clearance [mm]
    rMinClearMm   : REAL;   // 最小间隙 [mm] / Min clearance [mm]
    nLevel        : INT;    // 等级 / Level
    bBad          : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_LithiumCaseClearanceCalc := -999.0;
rClearWidthMm := 0.0;
rClearThickMm := 0.0;
rMinClearMm := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rCaseInnerWidthMm > -DL_BIG AND rCaseInnerWidthMm < DL_BIG)
   OR NOT (rCellWidthMm > -DL_BIG AND rCellWidthMm < DL_BIG)
   OR NOT (rCaseInnerThickMm > -DL_BIG AND rCaseInnerThickMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rCellThickMm > -DL_BIG AND rCellThickMm < DL_BIG)
   OR NOT (rMinClearWidthMm > -DL_BIG AND rMinClearWidthMm < DL_BIG)
   OR NOT (rMinClearThickMm > -DL_BIG AND rMinClearThickMm < DL_BIG)
   OR NOT (rMaxClearMm > -DL_BIG AND rMaxClearMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rCaseInnerWidthMm <= DL_EPS) OR (rCaseInnerThickMm <= DL_EPS) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rCellWidthMm <= DL_EPS) OR (rCellThickMm <= DL_EPS) THEN
    bBad := TRUE;   // 卷芯尺寸为零：未上料
    nLevel := 2;
    RETURN;
END_IF;
IF (rMinClearWidthMm < 0.0) OR (rMinClearThickMm < 0.0) OR (rMaxClearMm <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜单侧间隙（除以 2，与塞尺口径一致）
rClearWidthMm := (rCaseInnerWidthMm - rCellWidthMm) / 2.0;
rClearThickMm := (rCaseInnerThickMm - rCellThickMm) / 2.0;

// 段 5｜取较小值
IF rClearWidthMm < rClearThickMm THEN
    rMinClearMm := rClearWidthMm;
ELSE
    rMinClearMm := rClearThickMm;
END_IF;

// 段 6｜判级：过盈/不足优先（装配即失效），过大其次（循环窜动）
IF (rClearWidthMm < 0.0) OR (rClearThickMm < 0.0) THEN
    nLevel := 2;    // 过盈：压装会挤伤隔膜
ELSIF (rClearWidthMm < rMinClearWidthMm) OR (rClearThickMm < rMinClearThickMm) THEN
    nLevel := 2;
ELSIF (rClearWidthMm > rMaxClearMm) OR (rClearThickMm > rMaxClearMm) THEN
    nLevel := 1;    // 间隙过大，循环中卷芯窜动
END_IF;

FC_DL_LithiumCaseClearanceCalc := rMinClearMm;
END_FUNCTION
