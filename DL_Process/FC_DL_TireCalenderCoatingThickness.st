(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireCalenderCoatingThickness
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（压延挂胶）
 * 功能 (Function)       : 帘布压延挂胶厚度核算。压延后总厚 = 辊距 + 胶料弹性回复量，
 *                         扣掉帘布基厚后按两侧均分得单侧挂胶。回复量随线压与胶料门尼
 *                         变化，故必须由实测给入而不能当作常数；单侧挂胶不足是帘布
 *                         脱层与H抽出力不达标的首要原因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第五分册压延章
 *                         辊距-回复-挂胶厚度关系与 GB/T 9101 帘布 H 抽出试验口径；
 *                         独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 全部尺寸 mm；挂胶厚度单侧计。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rGapMm       : REAL ｜ 压延辊距 mm
// [IN   ] rSpringbackMm: REAL ｜ 胶料弹性回复量 mm（实测或门尼换算）
// [IN   ] rFabricMm    : REAL ｜ 帘布基厚 mm
// [IN   ] rTargetCoatMm: REAL ｜ 目标单侧挂胶 mm
// [IN   ] rCoatTolMm   : REAL ｜ 单侧挂胶允差 mm
// [OUT  ] rTotalMm     : REAL ｜ 压延总厚 mm
// [OUT  ] rCoatMm      : REAL ｜ 单侧挂胶 mm
// [OUT  ] rCoatGm2     : REAL ｜ 单侧挂胶面重 g/m²（按密度 1.15 计）
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 偏薄 2 严重偏薄或超厚
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 单侧挂胶   : REAL ｜ mm，非法时返回 -1.0
// 计算口径 / formula: 总厚=辊距+回复；单侧=(总厚−帘布)/2；面重=单侧·1.15·1000/1000 [g/m²]
// 调用示例 / usage:
//   rT := FC_DL_TireCalenderCoatingThickness(rGapMm := 1.15, rSpringbackMm := 0.22,
//           rFabricMm := 0.72, rTargetCoatMm := 0.32, rCoatTolMm := 0.03,
//           rTotalMm => rTot, rCoatMm => rT, rCoatGm2 => rGm, nLevel => nLv, bBad => bB);
// 扫描周期 / 500 ms 周期（随辊距与测厚仪刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；回复量须为同批胶料同门尼下的实测值
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireCalenderCoatingThickness : REAL
VAR_INPUT
    rGapMm        : REAL;   // 辊距 [mm] / Roll gap [mm]
    rSpringbackMm : REAL;   // 回复量 [mm] / Spring-back [mm]
    rFabricMm     : REAL;   // 帘布基厚 [mm] / Fabric thickness [mm]
    rTargetCoatMm : REAL;   // 目标单侧 [mm] / Target coat per side [mm]
    rCoatTolMm    : REAL;   // 允差 [mm] / Tolerance [mm]
END_VAR
VAR_OUTPUT
    rTotalMm      : REAL;   // 总厚 [mm] / Total thickness [mm]
    rCoatMm       : REAL;   // 单侧挂胶 [mm] / Coat per side [mm]
    rCoatGm2      : REAL;   // 单侧面重 [g/m2] / Coat weight [g/m2]
    nLevel        : INT;    // 等级 / Level
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDevMm        : REAL;   // 偏差 [mm] / Deviation [mm]
END_VAR
VAR CONSTANT
    DL_RHO    : REAL := 1.15;      // 挂胶密度 [g/cm3] / Coat density
    DL_BIG    : REAL := 1.0E12;    // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;    // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireCalenderCoatingThickness := -1.0;
rTotalMm := 0.0;
rCoatMm := 0.0;
rCoatGm2 := 0.0;
nLevel := 0;
bBad := FALSE;
rDevMm := 0.0;

// 段 2｜非有限拦截
IF NOT (rGapMm > -DL_BIG AND rGapMm < DL_BIG)
   OR NOT (rSpringbackMm > -DL_BIG AND rSpringbackMm < DL_BIG)
   OR NOT (rFabricMm > -DL_BIG AND rFabricMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rTargetCoatMm > -DL_BIG AND rTargetCoatMm < DL_BIG)
   OR NOT (rCoatTolMm > -DL_BIG AND rCoatTolMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：辊距/帘布/目标须正，回复量非负（负回复=被压实，非压延工况）
IF rGapMm <= DL_EPS OR rFabricMm <= DL_EPS OR rTargetCoatMm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rSpringbackMm < 0.0 OR rCoatTolMm < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜总厚与单侧挂胶
rTotalMm := rGapMm + rSpringbackMm;
IF rTotalMm <= rFabricMm THEN
    bBad := TRUE;   // 总厚不大于帘布厚：挂胶量为负，辊距或帘布厚度填错
    RETURN;
END_IF;
rCoatMm := (rTotalMm - rFabricMm) / 2.0;

// 段 5｜面重：mm 厚 × g/cm³ 数值即 1000 g/m² 的量级，按 1 mm = 1e-1 cm 折算
rCoatGm2 := rCoatMm * DL_RHO * 1000.0;
IF NOT (rCoatGm2 > -DL_BIG AND rCoatGm2 < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜分级：偏薄优先（脱层风险高），超厚单列
rDevMm := rCoatMm - rTargetCoatMm;
IF rDevMm <= -2.0 * rCoatTolMm THEN
    nLevel := 2;                       // 严重偏薄
ELSIF rDevMm <= -rCoatTolMm THEN
    nLevel := 1;                       // 偏薄
ELSIF rDevMm >= 2.0 * rCoatTolMm THEN
    nLevel := 2;                       // 严重超厚（浪费且易喷霜）
ELSIF rDevMm >= rCoatTolMm THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireCalenderCoatingThickness := rCoatMm;
END_FUNCTION
