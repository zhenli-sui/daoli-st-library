(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassCulletRatioCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（碎玻璃掺入）
 * 功能 (Function)       : 碎玻璃掺入比—能耗收益核算与上限保护。碎玻璃已过熔化反应，
 *                         省掉碳酸盐分解吸热与硅酸盐生成热，故掺入比每提高 10 个百分点
 *                         约省 2~3% 能耗；但掺入过高会带入过量细粉与有机物，窑内泡沫层增厚、
 *                         液面不稳，且碎玻璃成分漂移无处稀释。本件给收益并给"离上限还有
 *                         多少"的余量，避免只看省多少钱把窑烧坏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《玻璃工艺学》碎玻璃使用章与
 *                         GB/T 21340 平板玻璃单位产品能源消耗限额；线性折算与余量输出为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 掺入比 %，能耗 kJ/kg 玻璃，换算系数 每 1% 掺入的节省分率。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCulletPct     : REAL ｜ 碎玻璃掺入比 %（0~100）
// [IN   ] rBaseKjKg      : REAL ｜ 全新生料时的单位能耗 kJ/kg
// [IN   ] rSavePerPct    : REAL ｜ 每 1% 掺入的节省分率（典型 0.0025，即 10% 省 2.5%）
// [IN   ] rMaxPct        : REAL ｜ 工艺允许掺入上限 %
// [OUT  ] rEnergyKjKg    : REAL ｜ 折算单位能耗 kJ/kg
// [OUT  ] rSaveKjKg      : REAL ｜ 节省量 kJ/kg
// [OUT  ] rSavePct       : REAL ｜ 节省率 %
// [OUT  ] rHeadroomPct   : REAL ｜ 离上限余量 百分点
// [OUT  ] nLevel         : INT  ｜ 0 正常 1 接近上限 2 超上限
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 折算能耗       : REAL ｜ kJ/kg，非法时返回 -1.0
// 计算口径 / formula: E=E0·(1−k·掺入比)；节省=E0−E；余量=上限−掺入比
// 调用示例 / usage:
//   rE := FC_DL_GlassCulletRatioCalc(rCulletPct := 45.0, rBaseKjKg := 6200.0,
//           rSavePerPct := 0.0025, rMaxPct := 60.0, rEnergyKjKg => rEk,
//           rSaveKjKg => rSv, rSavePct => rSp, rHeadroomPct => rHr,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（配料单变更时调用一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；线性折算仅适用于 0~70% 区间，超区间收益递减
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassCulletRatioCalc : REAL
VAR_INPUT
    rCulletPct  : REAL;   // 掺入比 [%] / Cullet ratio [%]
    rBaseKjKg   : REAL;   // 基准能耗 [kJ/kg] / Base energy [kJ/kg]
    rSavePerPct : REAL;   // 每 1% 节省分率 [-] / Saving per percent [-]
    rMaxPct     : REAL;   // 允许上限 [%] / Allowed maximum [%]
END_VAR
VAR_OUTPUT
    rEnergyKjKg  : REAL;   // 折算能耗 [kJ/kg] / Converted energy [kJ/kg]
    rSaveKjKg    : REAL;   // 节省量 [kJ/kg] / Saved energy [kJ/kg]
    rSavePct     : REAL;   // 节省率 [%] / Saving [%]
    rHeadroomPct : REAL;   // 离上限余量 [百分点] / Headroom [pp]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rFactor : REAL;   // 能耗系数 [-] / Energy factor [-]
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_NEAR  : REAL := 5.0;      // 近限带宽 [百分点] / Near-limit band [pp]
    DL_FLOOR : REAL := 0.30;     // 系数下限 [-] / Factor floor
END_VAR

// 段 1｜预置
FC_DL_GlassCulletRatioCalc := -1.0;
rEnergyKjKg := 0.0;
rSaveKjKg := 0.0;
rSavePct := 0.0;
rHeadroomPct := 0.0;
nLevel := 0;
bBad := FALSE;
rFactor := 1.0;

// 段 2｜非有限拦截
IF NOT (rCulletPct > -DL_BIG AND rCulletPct < DL_BIG)
   OR NOT (rBaseKjKg > -DL_BIG AND rBaseKjKg < DL_BIG)
   OR NOT (rSavePerPct > -DL_BIG AND rSavePerPct < DL_BIG)
   OR NOT (rMaxPct > -DL_BIG AND rMaxPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：掺入比与上限须在 0~100；基准能耗为正；系数非负
IF (rCulletPct < 0.0) OR (rCulletPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rMaxPct <= 0.0) OR (rMaxPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rBaseKjKg <= 0.0) OR (rSavePerPct < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜线性折算（系数设地板，防极端参数把能耗算成 0 或负数）
rFactor := 1.0 - rSavePerPct * rCulletPct;
IF rFactor < DL_FLOOR THEN
    rFactor := DL_FLOOR;   // 线性模型在极高掺入下失效，钳制并保留判级提示
END_IF;
rEnergyKjKg := rBaseKjKg * rFactor;
rSaveKjKg := rBaseKjKg - rEnergyKjKg;
rSavePct := rSaveKjKg / rBaseKjKg * 100.0;

// 段 5｜上限余量与分级
rHeadroomPct := rMaxPct - rCulletPct;
IF rCulletPct > rMaxPct THEN
    nLevel := 2;
ELSIF rHeadroomPct <= DL_NEAR THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_GlassCulletRatioCalc := rEnergyKjKg;
END_FUNCTION
