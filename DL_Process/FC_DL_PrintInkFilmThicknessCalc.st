(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintInkFilmThicknessCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（墨膜计量）
 * 功能 (Function)       : 印刷墨膜厚度核算。墨量以 g/m² 计量，膜厚以 µm 计量，两者差一个
 *                         密度因子：t(µm) = m(g/m²) / ρ(g/cm³)。单位推导：1 g/m² ÷ 1 g/cm³
 *                         = 1e-4 cm = 1 µm，所以数值上直接相除即得微米。密度取 1.05 左右
 *                         的油墨，若误用水的 1.0 会把膜厚高估 5%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据胶印墨膜 1~3 µm、凹印 3~8 µm 工艺窗口
 *                         与油墨密度 1.0~1.15 g/cm³ 实测范围；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 墨量 g/m²；密度 g/cm³；膜厚 µm；容差按 µm 给。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rInkGsm      : REAL ｜ 墨量 g/m²
// [IN   ] rDensityGcm3 : REAL ｜ 油墨密度 g/cm³
// [IN   ] rTargetUm    : REAL ｜ 目标膜厚 µm
// [IN   ] rTolUm       : REAL ｜ 允许偏差 µm
// [OUT  ] rThkUm       : REAL ｜ 计算膜厚 µm
// [OUT  ] rDevUm       : REAL ｜ 偏差 µm
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 预警 2 报警
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 膜厚 µm      : REAL
// 计算口径 / formula: t_um = gsm / rho（1 g/m² ÷ 1 g/cm³ ≡ 1 µm）
// 调用示例 / usage:
//   rT := FC_DL_PrintInkFilmThicknessCalc(rInkGsm := 2.1, rDensityGcm3 := 1.05,
//   rTargetUm := 2.0, rTolUm := 0.3, rThkUm => rT, rDevUm => rD,
//   nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  事件触发（每批墨量称重一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；密度正定闸与物理域闸内置
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintInkFilmThicknessCalc : REAL
VAR_INPUT
    rInkGsm      : REAL;   // 墨量 [g/m2] / Ink laydown [g/m2]
    rDensityGcm3 : REAL;   // 油墨密度 [g/cm3] / Ink density [g/cm3]
    rTargetUm    : REAL;   // 目标膜厚 [um] / Target film thickness [um]
    rTolUm       : REAL;   // 允许偏差 [um] / Allowed deviation [um]
END_VAR
VAR_OUTPUT
    rThkUm       : REAL;   // 膜厚 [um] / Film thickness [um]
    rDevUm       : REAL;   // 偏差 [um] / Deviation [um]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAbs : REAL;           // 偏差绝对值 [um] / Absolute deviation [um]
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_RHO_MIN : REAL := 0.8;  // 油墨密度下限 [g/cm3] / Ink density lower bound
    DL_RHO_MAX : REAL := 1.6;  // 油墨密度上限 [g/cm3] / Ink density upper bound
END_VAR

FC_DL_PrintInkFilmThicknessCalc := 0.0;
rThkUm := 0.0;
rDevUm := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rInkGsm > -DL_BIG AND rInkGsm < DL_BIG)
   OR NOT (rDensityGcm3 > -DL_BIG AND rDensityGcm3 < DL_BIG)
   OR NOT (rTargetUm > -DL_BIG AND rTargetUm < DL_BIG)
   OR NOT (rTolUm > -DL_BIG AND rTolUm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF rInkGsm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 密度必须落在油墨真实区间，落在水或金属区间说明参数填错
IF (rDensityGcm3 < DL_RHO_MIN) OR (rDensityGcm3 > DL_RHO_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTargetUm <= 0.0) OR (rTolUm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rThkUm := rInkGsm / rDensityGcm3;
rDevUm := rThkUm - rTargetUm;
rAbs := rDevUm;
IF rAbs < 0.0 THEN
    rAbs := -rAbs;
END_IF;

IF rAbs >= 2.0 * rTolUm THEN
    nLevel := 2;
ELSIF rAbs >= rTolUm THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PrintInkFilmThicknessCalc := rThkUm;
END_FUNCTION
