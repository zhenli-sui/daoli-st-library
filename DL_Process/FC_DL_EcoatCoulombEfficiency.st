(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EcoatCoulombEfficiency
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车涂装电泳
 * 功能 (Function)       : 电泳膜厚预测与库仑效率核算。电泳（E-coat）的膜厚不由
 *                         时间决定，而由"通过的电量"决定——这是它与喷涂最大的区别，
 *                         也是现场最常误解的一点：想加厚就加时间，结果只是把已有
 *                         膜层冲刷出针孔。膜厚 ≈ 库仑效率 × 电量 / 面积，电量 = 电流
 *                         × 时间。三个必须显式的边界：① 电压高于击穿阈值会出针孔，
 *                         此时膜厚再够也是废品；② 槽液温度影响库仑效率（温度低，
 *                         膜薄且致密度差）；③ 工件面积算错（挂具遮挡、内外表面），
 *                         膜厚会系统性偏移，故输出"每平方米电量"便于与工艺卡对账。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据阴极电泳库仑效率（Coulombic
 *                         efficiency）与 Faraday 沉积量关系独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 电流 A、时间 s、面积 m²；库仑效率单位 µm·m²/C（典型
 *                         0.012~0.020）。击穿阈值按 V/µm 折算后与实测电压比。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCurrentA    : REAL ｜ 平均电流 A
// [IN   ] rTimeS       : REAL ｜ 通电时间 s
// [IN   ] rAreaM2      : REAL ｜ 工件面积 m²
// [IN   ] rEffUmM2PerC : REAL ｜ 库仑效率 µm·m²/C
// [IN   ] rVoltageV    : REAL ｜ 实际电压 V
// [IN   ] rFilmTargetUm: REAL ｜ 目标膜厚 µm
// [IN   ] rVoltMaxV    : REAL ｜ 允许最高电压 V
// [IN   ] rBathTempC   : REAL ｜ 槽液温度 ℃
// [IN   ] rBathTempMinC: REAL ｜ 温度下限 ℃
// [OUT  ] rChargeC     : REAL ｜ 通过电量 C
// [OUT  ] rChargePerM2 : REAL ｜ 单位面积电量 C/m²
// [OUT  ] rFilmUm      : REAL ｜ 预测膜厚 µm
// [OUT  ] rFilmGapUm   : REAL ｜ 与目标差 µm
// [OUT  ] bPinHoleRisk : BOOL ｜ 电压超限（针孔风险）
// [OUT  ] bTooCold     : BOOL ｜ 槽温不足
// [OUT  ] bUnderFilm   : BOOL ｜ 膜厚不足 90%
// [OUT  ] bBad         : BOOL ｜ 参数非法
// [RET  ] 预测膜厚 µm  : REAL
// 计算口径 / formula: Q = I*t；膜厚 = eff*Q/面积；单位面积电量 = Q/面积
// 调用示例 / usage: r := FC_DL_EcoatCoulombEfficiency(rCurrentA := 420.0, rTimeS := 180.0,
//   rAreaM2 := 42.0, rEffUmM2PerC := 0.016, rVoltageV := 260.0, rFilmTargetUm := 20.0,
//   rVoltMaxV := 300.0, rBathTempC := 28.0, rBathTempMinC := 26.0, rChargeC => rQ,
//   rChargePerM2 => rQm, rFilmUm => rF, rFilmGapUm => rG, bPinHoleRisk => bPh,
//   bTooCold => bTc, bUnderFilm => bUf, bBad => bBd);
// 扫描周期 / scan:  每台工件电泳结束后调用；FC 无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EcoatCoulombEfficiency : REAL
VAR_INPUT
    rCurrentA     : REAL;
    rTimeS        : REAL;
    rAreaM2       : REAL;
    rEffUmM2PerC  : REAL := 0.016;
    rVoltageV     : REAL;
    rFilmTargetUm : REAL := 20.0;
    rVoltMaxV     : REAL := 300.0;
    rBathTempC    : REAL := 28.0;
    rBathTempMinC : REAL := 26.0;
END_VAR
VAR_OUTPUT
    rChargeC     : REAL;
    rChargePerM2 : REAL;
    rFilmUm      : REAL;
    rFilmGapUm   : REAL;
    bPinHoleRisk : BOOL;
    bTooCold     : BOOL;
    bUnderFilm   : BOOL;
    bBad         : BOOL;
END_VAR
VAR
    rEff : REAL;
END_VAR

FC_DL_EcoatCoulombEfficiency := 0.0;
rChargeC := 0.0;
rChargePerM2 := 0.0;
rFilmUm := 0.0;
rFilmGapUm := 0.0;
bPinHoleRisk := FALSE;
bTooCold := FALSE;
bUnderFilm := FALSE;
bBad := FALSE;

IF (rCurrentA < 0.0) OR (rTimeS <= 0.0) OR (rAreaM2 <= 0.0) OR (rEffUmM2PerC <= 0.0)
   OR (rFilmTargetUm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

bPinHoleRisk := (rVoltMaxV > 0.0) AND (rVoltageV > rVoltMaxV);
bTooCold := rBathTempC < rBathTempMinC;

rChargeC := rCurrentA * rTimeS;
rChargePerM2 := rChargeC / rAreaM2;

// 槽温低时库仑效率下降：按每低于下限 1℃ 折减 1.5%，下限 0.7 倍
rEff := rEffUmM2PerC;
IF bTooCold THEN
    rEff := rEff * (1.0 - 0.015 * (rBathTempMinC - rBathTempC));
    IF rEff < rEffUmM2PerC * 0.7 THEN
        rEff := rEffUmM2PerC * 0.7;
    END_IF;
END_IF;

rFilmUm := rEff * rChargeC / rAreaM2;
rFilmGapUm := rFilmUm - rFilmTargetUm;
bUnderFilm := rFilmUm < rFilmTargetUm * 0.9;

FC_DL_EcoatCoulombEfficiency := rFilmUm;
END_FUNCTION
