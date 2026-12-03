(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumWindingOverhangCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 卷绕对齐）
 * 功能 (Function)       : 卷绕电芯的负极包覆余量（overhang）核算。锂离子电池的
 *                         铁律是"负极必须比正极四周都大一圈"：充电时锂离子从正极
 *                         脱出、嵌入负极，若正极边缘超出负极，边缘处没有可嵌入的
 *                         负极活性物质，锂就会以金属锂形式析出（析锂），轻则容量
 *                         衰减加速，重则形成锂枝晶刺穿隔膜、内短路起火。
 *                         所以 overhang 是安全项而不是质量项：宽度方向、长度方向
 *                         各算一次，任一方向为负即"正极外露"，必须直接判废，
 *                         不存在"超差但可用"的中间地带。
 *                         常见的算法错误是只算宽度方向（因为宽度最容易测），
 *                         而长度方向的余量在卷绕末端最薄——收尾那一圈的正极
 *                         若比负极长，整个电芯的安全边界就破了。
 *                         余量也不是越大越好：过大浪费体积能量密度，且负极
 *                         多余部分在化成时首效偏低，所以给上限提示（1 级）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》
 *                         卷绕与极片匹配章（N/P 与 overhang 设计）、GB 38031
 *                         电动汽车用动力蓄电池安全要求（内短路防护）；
 *                         双方向余量与上下限判定为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 尺寸 mm，余量 mm（单侧）。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rAnodeWidthMm   : REAL ｜ 负极片宽度 mm
// [IN   ] rCathodeWidthMm : REAL ｜ 正极片宽度 mm
// [IN   ] rAnodeLenMm     : REAL ｜ 负极片长度 mm
// [IN   ] rCathodeLenMm   : REAL ｜ 正极片长度 mm
// [IN   ] rMinOverhangMm  : REAL ｜ 单侧最小余量 mm（工艺下限）
// [IN   ] rMaxOverhangMm  : REAL ｜ 单侧最大余量 mm（体积利用率上限）
// [OUT  ] rWidthOverMm    : REAL ｜ 宽度方向单侧余量 mm
// [OUT  ] rLenOverMm      : REAL ｜ 长度方向单侧余量 mm
// [OUT  ] rMinOverMm      : REAL ｜ 两方向余量的较小值 mm
// [OUT  ] nLevel          : INT  ｜ 0 合格 1 余量偏大 2 外露/不足或入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 最小余量 mm     : REAL ｜ 非法时返回 -999
// 计算口径 / formula:
//   宽度余量 = (负极宽 − 正极宽)/2；长度余量 = (负极长 − 正极长)/2
//   任一余量 ≤0 判正极外露（2 级）；小于下限判 2 级；大于上限判 1 级
// 调用示例 / usage:
//   rO := FC_DL_LithiumWindingOverhangCalc(rAnodeWidthMm := 92.5, rCathodeWidthMm := 90.0,
//           rAnodeLenMm := 1820.0, rCathodeLenMm := 1815.0, rMinOverhangMm := 0.8,
//           rMaxOverhangMm := 2.5, rWidthOverMm => rWo, rLenOverMm => rLo,
//           rMinOverMm => rMo, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每卷抽测首件；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，无浮点特殊值依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumWindingOverhangCalc : REAL
VAR_INPUT
    rAnodeWidthMm   : REAL;   // 负极宽 [mm] / Anode width [mm]
    rCathodeWidthMm : REAL;   // 正极宽 [mm] / Cathode width [mm]
    rAnodeLenMm     : REAL;   // 负极长 [mm] / Anode length [mm]
    rCathodeLenMm   : REAL;   // 正极长 [mm] / Cathode length [mm]
    rMinOverhangMm  : REAL;   // 余量下限 [mm] / Min overhang [mm]
    rMaxOverhangMm  : REAL;   // 余量上限 [mm] / Max overhang [mm]
END_VAR
VAR_OUTPUT
    rWidthOverMm : REAL;   // 宽度余量 [mm] / Width overhang [mm]
    rLenOverMm   : REAL;   // 长度余量 [mm] / Length overhang [mm]
    rMinOverMm   : REAL;   // 最小余量 [mm] / Min overhang [mm]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_LithiumWindingOverhangCalc := -999.0;
rWidthOverMm := 0.0;
rLenOverMm := 0.0;
rMinOverMm := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rAnodeWidthMm > -DL_BIG AND rAnodeWidthMm < DL_BIG)
   OR NOT (rCathodeWidthMm > -DL_BIG AND rCathodeWidthMm < DL_BIG)
   OR NOT (rAnodeLenMm > -DL_BIG AND rAnodeLenMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rCathodeLenMm > -DL_BIG AND rCathodeLenMm < DL_BIG)
   OR NOT (rMinOverhangMm > -DL_BIG AND rMinOverhangMm < DL_BIG)
   OR NOT (rMaxOverhangMm > -DL_BIG AND rMaxOverhangMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rAnodeWidthMm <= DL_EPS) OR (rAnodeLenMm <= DL_EPS)
   OR (rCathodeWidthMm <= DL_EPS) OR (rCathodeLenMm <= DL_EPS) THEN
    bBad := TRUE;   // 尺寸为零：未上料或测头未触发
    nLevel := 2;
    RETURN;
END_IF;
IF rMaxOverhangMm <= rMinOverhangMm THEN
    bBad := TRUE;   // 上下限反了
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜双方向单侧余量（除以 2 是因为总差值两侧分摊）
rWidthOverMm := (rAnodeWidthMm - rCathodeWidthMm) / 2.0;
rLenOverMm := (rAnodeLenMm - rCathodeLenMm) / 2.0;

// 段 5｜取较小值（安全边界由最薄的那一侧决定）
IF rWidthOverMm < rLenOverMm THEN
    rMinOverMm := rWidthOverMm;
ELSE
    rMinOverMm := rLenOverMm;
END_IF;

// 段 6｜判级：外露是硬废，不足是超差，过大是体积浪费
IF (rWidthOverMm <= 0.0) OR (rLenOverMm <= 0.0) THEN
    nLevel := 2;    // 正极外露，析锂风险，直接判废
ELSIF rMinOverMm < rMinOverhangMm THEN
    nLevel := 2;    // 余量不足下限
ELSIF rWidthOverMm > rMaxOverhangMm THEN
    nLevel := 1;    // 余量过大，能量密度受损
END_IF;

FC_DL_LithiumWindingOverhangCalc := rMinOverMm;
END_FUNCTION
