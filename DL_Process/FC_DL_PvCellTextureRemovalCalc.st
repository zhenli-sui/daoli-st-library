(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellTextureRemovalCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片湿法 / 制绒）
 * 功能 (Function)       : 碱制绒减重率与单面去除厚度核算。制绒槽的控制量本质是
 *                         "去掉了多少硅"，而现场唯一的直接量是称重差。减重率
 *                         （相对原始片重）是最稳的过程指标，但它不能直接当去除
 *                         厚度用——必须除以面积与硅密度。换算里有两处固定坑：
 *                         一是单位，g ÷ (cm² × g/cm³) 得到 cm，要乘 1e4 才是 µm，
 *                         漏乘会得到 0.0003 这种"看着像报废"的数；
 *                         二是双面性，碱制绒是双面同时进行，正反各去一半，不除 2
 *                         会把去除厚度算成两倍，工艺员据此缩短时间就会绒面不足。
 *                         减重率过低（绒面没长起来，反射率高、短路电流低）与过高
 *                         （金字塔过大、栅线印刷断线、碎片率上升）都要告警，
 *                         且方向不同不能合并成一个"超差"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         制绒章（碱制绒反应与减重率控制）、GB/T 26071 单晶硅片；
 *                         双面折算与双向判级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 质量 g，面积 cm²，厚度 µm，密度 g/cm³。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMassBeforeG   : REAL ｜ 制绒前单片质量 g
// [IN   ] rMassAfterG    : REAL ｜ 制绒后单片质量 g
// [IN   ] rWaferAreaCm2  : REAL ｜ 单片面积 cm²（156 片约 238）
// [IN   ] rSiDensity     : REAL ｜ 硅密度 g/cm³（取 2.33）
// [IN   ] rTargetRemoval : REAL ｜ 目标单面去除厚度 µm
// [OUT  ] rRemovalPct    : REAL ｜ 减重率 %
// [OUT  ] rRemovalUm     : REAL ｜ 单面去除厚度 µm
// [OUT  ] rDevPct        : REAL ｜ 相对目标偏差 %（正=过腐蚀）
// [OUT  ] nLevel         : INT  ｜ 0 合格 1 边缘 2 欠/过腐蚀或入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 单面去除 µm    : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   减重率 % = (前 − 后)/前 × 100
//   双面总去除 cm = 减重 g /(面积 cm² × 密度 g/cm³)
//   单面去除 µm = 总去除 × 1e4 / 2
// 调用示例 / usage:
//   rR := FC_DL_PvCellTextureRemovalCalc(rMassBeforeG := 11.20, rMassAfterG := 10.78,
//           rWaferAreaCm2 := 238.0, rSiDensity := 2.33, rTargetRemoval := 4.0,
//           rRemovalPct => rRp, rRemovalUm => rRu, rDevPct => rDv,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批/每篮称重后算一次；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，无浮点特殊值依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellTextureRemovalCalc : REAL
VAR_INPUT
    rMassBeforeG   : REAL;   // 制绒前质量 [g] / Mass before [g]
    rMassAfterG    : REAL;   // 制绒后质量 [g] / Mass after [g]
    rWaferAreaCm2  : REAL;   // 单片面积 [cm2] / Wafer area [cm2]
    rSiDensity     : REAL;   // 硅密度 [g/cm3] / Silicon density [g/cm3]
    rTargetRemoval : REAL;   // 目标单面去除 [um] / Target removal [um]
END_VAR
VAR_OUTPUT
    rRemovalPct : REAL;   // 减重率 [%] / Mass loss [%]
    rRemovalUm  : REAL;   // 单面去除 [um] / Per-side removal [um]
    rDevPct     : REAL;   // 偏差 [%] / Deviation [%]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR
    rDm     : REAL;   // 减重 [g] / Mass loss [g]
    rVolCm3 : REAL;   // 去除体积 [cm3] / Removed volume [cm3]
    rTotUm  : REAL;   // 双面总去除 [um] / Total removal both sides [um]
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_TOL_1 : REAL := 8.0;      // 一级偏差带 [%] / Level-1 band [%]
    DL_TOL_2 : REAL := 15.0;     // 二级偏差带 [%] / Level-2 band [%]
END_VAR

// 段 1｜预置
FC_DL_PvCellTextureRemovalCalc := -1.0;
rRemovalPct := 0.0;
rRemovalUm := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;
rDm := 0.0;
rVolCm3 := 0.0;
rTotUm := 0.0;

// 段 2｜非有限拦截
IF NOT (rMassBeforeG > -DL_BIG AND rMassBeforeG < DL_BIG)
   OR NOT (rMassAfterG > -DL_BIG AND rMassAfterG < DL_BIG)
   OR NOT (rWaferAreaCm2 > -DL_BIG AND rWaferAreaCm2 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rSiDensity > -DL_BIG AND rSiDensity < DL_BIG)
   OR NOT (rTargetRemoval > -DL_BIG AND rTargetRemoval < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rMassBeforeG <= DL_EPS) OR (rWaferAreaCm2 <= DL_EPS) THEN
    bBad := TRUE;   // 片重或面积为零，减重率与厚度都无定义
    nLevel := 2;
    RETURN;
END_IF;
IF rMassAfterG > rMassBeforeG THEN
    bBad := TRUE;   // 制绒后变重：称重串号或沾污，数据不可用
    nLevel := 2;
    RETURN;
END_IF;
IF (rSiDensity < 2.0) OR (rSiDensity > 2.6) THEN
    bBad := TRUE;   // 硅密度越界，多为单位混用
    nLevel := 2;
    RETURN;
END_IF;
IF rTargetRemoval <= 0.0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜减重率
rDm := rMassBeforeG - rMassAfterG;
rRemovalPct := rDm / rMassBeforeG * 100.0;

// 段 5｜体积 → 双面厚度 → 单面（cm 换 µm 乘 1e4，双面除 2）
rVolCm3 := rDm / rSiDensity;
rTotUm := rVolCm3 / rWaferAreaCm2 * 1.0E4;
rRemovalUm := rTotUm / 2.0;

// 段 6｜偏差与判级（欠腐蚀与过腐蚀方向不同，都判 2 级但语义分开）
rDevPct := (rRemovalUm - rTargetRemoval) / rTargetRemoval * 100.0;
IF (rDevPct < -DL_TOL_2) OR (rDevPct > DL_TOL_2) THEN
    nLevel := 2;
ELSIF (rDevPct < -DL_TOL_1) OR (rDevPct > DL_TOL_1) THEN
    nLevel := 1;
END_IF;

FC_DL_PvCellTextureRemovalCalc := rRemovalUm;
END_FUNCTION
