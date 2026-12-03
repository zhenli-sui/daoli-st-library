(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCoatingBladeGsmCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 刮刀计量）
 * 功能 (Function)       : 刮刀（或计量棒）涂布量换算。在线只测得到"计量间隙"和
 *                         "湿膜厚"，交易结算与工艺卡看的是干涂布量 g/m²，中间
 *                         隔着"湿膜厚 × 涂料密度 × 固含量"这一乘。三个量少乘
 *                         任何一个都会得到量级错的数：漏固含 → 干量虚高 1.6 倍；
 *                         漏密度 → 拿 1.0 当涂料密度，实际涂料 1.35~1.55，偏低
 *                         三成。单位上 1 µm 湿膜铺 1 m² 恰好等于 1 cm³，所以
 *                         g/m² = µm × (g/cm³) × 固含，不需要再除 1000——这一步
 *                         是最常被"补一个 /1000"补坏的。
 *                         保留系数（计量间隙中真正被带走的比例）必须由现场标定，
 *                         不同车速/粘度下差别很大，本件只做换算与判级，不猜系数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《涂布加工纸》刮刀涂布计量章、
 *                         涂料密度与固含量换算；保留系数标定口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 间隙 µm，密度 g/cm³，固含 %，涂布量 g/m²，车速 m/min。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMeterGapUm   : REAL ｜ 刮刀/计量棒计量间隙 µm
// [IN   ] rRetainFactor : REAL ｜ 膜厚保留系数（0~1，现场标定） -
// [IN   ] rDensityGcm3  : REAL ｜ 涂料湿密度 g/cm³（常 1.35~1.55）
// [IN   ] rSolidsPct    : REAL ｜ 涂料固含量 %
// [IN   ] rTargetGsm    : REAL ｜ 目标干涂布量 g/m²
// [OUT  ] rWetFilmUm    : REAL ｜ 实际湿膜厚 µm
// [OUT  ] rDryGsm       : REAL ｜ 干涂布量 g/m²
// [OUT  ] rDevPct       : REAL ｜ 相对目标偏差 %（正=超涂）
// [OUT  ] nLevel        : INT  ｜ 0 合格 1 边缘 2 超差或入参非法
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 干涂布量 g/m² : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   湿膜厚 = 计量间隙 × 保留系数
//   干涂布量 g/m² = 湿膜厚 µm × 湿密度 g/cm³ × 固含/100
//   偏差 % = (干涂布量 − 目标)/目标 × 100
// 调用示例 / usage:
//   rG := FC_DL_PaperCoatingBladeGsmCalc(rMeterGapUm := 120.0, rRetainFactor := 0.72,
//           rDensityGcm3 := 1.42, rSolidsPct := 62.0, rTargetGsm := 12.0,
//           rWetFilmUm => rWf, rDryGsm => rDg, rDevPct => rDv,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 中周期（1~5 s；与在线定量仪同步即可，无积分环节）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  仅四则与比较，无浮点特殊值依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCoatingBladeGsmCalc : REAL
VAR_INPUT
    rMeterGapUm   : REAL;   // 计量间隙 [um] / Metering gap [um]
    rRetainFactor : REAL;   // 膜厚保留系数 [-] / Film retention factor
    rDensityGcm3  : REAL;   // 湿密度 [g/cm3] / Wet density [g/cm3]
    rSolidsPct    : REAL;   // 固含量 [%] / Solids [%]
    rTargetGsm    : REAL;   // 目标干量 [g/m2] / Target dry coat weight [g/m2]
END_VAR
VAR_OUTPUT
    rWetFilmUm : REAL;   // 湿膜厚 [um] / Wet film [um]
    rDryGsm    : REAL;   // 干涂布量 [g/m2] / Dry coat weight [g/m2]
    rDevPct    : REAL;   // 偏差 [%] / Deviation [%]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_TOL_1 : REAL := 3.0;      // 一级偏差带 [%] / Level-1 deviation band [%]
    DL_TOL_2 : REAL := 6.0;      // 二级偏差带 [%] / Level-2 deviation band [%]
END_VAR

// 段 1｜预置
FC_DL_PaperCoatingBladeGsmCalc := -1.0;
rWetFilmUm := 0.0;
rDryGsm := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rMeterGapUm > -DL_BIG AND rMeterGapUm < DL_BIG)
   OR NOT (rRetainFactor > -DL_BIG AND rRetainFactor < DL_BIG)
   OR NOT (rDensityGcm3 > -DL_BIG AND rDensityGcm3 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rSolidsPct > -DL_BIG AND rSolidsPct < DL_BIG)
   OR NOT (rTargetGsm > -DL_BIG AND rTargetGsm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rMeterGapUm <= 0.0) OR (rTargetGsm <= DL_EPS) THEN
    bBad := TRUE;   // 间隙非正或目标为零，偏差无分母
    nLevel := 2;
    RETURN;
END_IF;
IF (rRetainFactor <= 0.0) OR (rRetainFactor > 1.0) THEN
    bBad := TRUE;   // 保留系数只能落在 (0,1]，>1 等于膜比间隙还厚
    nLevel := 2;
    RETURN;
END_IF;
IF (rDensityGcm3 <= 0.5) OR (rDensityGcm3 > 3.0) THEN
    bBad := TRUE;   // 涂料密度越界，多为单位混用（kg/m3 当 g/cm3）
    nLevel := 2;
    RETURN;
END_IF;
IF (rSolidsPct <= 0.0) OR (rSolidsPct > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜湿膜厚 → 干涂布量（单位自洽：um × g/cm3 × % 直接得 g/m2）
rWetFilmUm := rMeterGapUm * rRetainFactor;
rDryGsm := rWetFilmUm * rDensityGcm3 * rSolidsPct / 100.0;

// 段 5｜偏差与判级
rDevPct := (rDryGsm - rTargetGsm) / rTargetGsm * 100.0;
IF (rDevPct > DL_TOL_2) OR (rDevPct < -DL_TOL_2) THEN
    nLevel := 2;
ELSIF (rDevPct > DL_TOL_1) OR (rDevPct < -DL_TOL_1) THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperCoatingBladeGsmCalc := rDryGsm;
END_FUNCTION
