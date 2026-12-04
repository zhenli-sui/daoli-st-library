(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgThetaJcCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   结到壳热阻 Rθjc 的一维串联估算：硅片 + 装片胶 + 铜壳三段热阻相加。
 *   ① 热阻单位是 K/W，层热阻 = 厚度/(导热率×面积)；面积单位必须是 m²，
 *      用 mm² 不换算会让热阻小 10⁶ 倍（算出 0.0001 K/W 这种不可能的漂亮数字）；
 *   ② 芯片面积远小于封装外壳，扩散角使有效散热面积大于芯片面积，
 *      一维模型因此偏保守（偏高 20~40%），必须写明"上界估算"，
 *      不能当成 datasheet 值用于结温限值判定；
 *   ③ 结温校核 Tj = Tc + P×Rθjc 中 Tc 是壳温实测点（散热器接触面），
 *      不是环境温度；用环境温度代入会把结温算低十几度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JESD51-1/JESD51-14
 *                         （热阻定义与瞬态双界面法）；JESD51-2A（自然对流测试）；
 *                         硅 148 W/(m·K)、铜 385、导热胶 1~5 见材料手册通则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 长度 mm、面积 mm²、导热率 W/(m·K)、热阻 K/W、功率 W
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rDieAreaMm2   : REAL ｜ 芯片面积 mm²
// [IN ] rDieThickUm   : REAL ｜ 芯片厚度 µm
// [IN ] rTimThickUm   : REAL ｜ 装片胶层厚度 µm
// [IN ] rTimK         : REAL ｜ 胶导热率 W/(m·K)（1~5）
// [IN ] rCaseThickUm  : REAL ｜ 铜壳/引线框架厚度 µm
// [IN ] rPowerW       : REAL ｜ 器件功耗 W
// [IN ] rCaseTempC    : REAL ｜ 壳温实测 °C
// [OUT] rRDie        : REAL ｜ 硅片热阻 K/W
// [OUT] rRTim        : REAL ｜ 胶层热阻 K/W
// [OUT] rRCase       : REAL ｜ 壳体热阻 K/W
// [OUT] rRjc         : REAL ｜ 合计结壳热阻 K/W（上界）
// [OUT] rTjC         : REAL ｜ 估算结温 °C
// [OUT] bOverTemp    : BOOL ｜ 结温 > 125 °C
// [OUT] bBad         : BOOL ｜ 入参非法
// [RET] 可用         : BOOL（非 bBad）
// 计算口径 / formula: R = t/(k*A)；A 由 mm² 乘 1e-6 转 m²；Tj = Tc + P*Rjc
// 调用示例 / usage:
//   bOk := FC_DL_PkgThetaJcCalc(rDieAreaMm2 := 6.25, rDieThickUm := 200.0,
//            rTimThickUm := 25.0, rTimK := 2.0, rCaseThickUm := 800.0,
//            rPowerW := 2.5, rCaseTempC := 85.0, rRDie => rR1, rRTim => rR2,
//            rRCase => rR3, rRjc => rRt, rTjC => rTj, bOverTemp => bO, bBad => bB);
// 扫描周期 / scan:  设计选型时算一次；壳温或功耗变化 >10% 时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgThetaJcCalc : BOOL
VAR_INPUT
    rDieAreaMm2  : REAL;   // 芯片面积 / Die area
    rDieThickUm  : REAL;   // 芯片厚度 / Die thickness
    rTimThickUm  : REAL;   // 胶层厚度 / TIM thickness
    rTimK        : REAL;   // 胶导热率 / TIM conductivity
    rCaseThickUm : REAL;   // 壳体厚度 / Case thickness
    rPowerW      : REAL;   // 功耗 / Power
    rCaseTempC   : REAL;   // 壳温 / Case temperature
END_VAR
VAR_OUTPUT
    rRDie     : REAL;   // 硅片热阻 / Die resistance
    rRTim     : REAL;   // 胶热阻 / TIM resistance
    rRCase    : REAL;   // 壳体热阻 / Case resistance
    rRjc      : REAL;   // 合计 / Total
    rTjC      : REAL;   // 结温 / Junction temperature
    bOverTemp : BOOL;   // 超温 / Over temperature
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAreaM2  : REAL;   // 面积 m² / Area in m²
    rDieM    : REAL;   // 厚度 m / Thickness in m
    rTimM    : REAL;   // 胶厚 m
    rCaseM   : REAL;   // 壳厚 m
END_VAR
VAR CONSTANT
    DL_MM2_M2  : REAL := 0.000001;   // mm² → m²
    DL_UM_M    : REAL := 0.000001;   // µm → m
    DL_K_SI    : REAL := 148.0;      // 硅导热率
    DL_K_CU    : REAL := 385.0;      // 铜导热率
    DL_TJ_MAX  : REAL := 125.0;      // 结温上限
END_VAR

FC_DL_PkgThetaJcCalc := FALSE;
rRDie := 0.0; rRTim := 0.0; rRCase := 0.0; rRjc := 0.0; rTjC := 0.0;
bOverTemp := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rDieAreaMm2 <= 0.0) OR (rDieThickUm <= 0.0) OR (rTimThickUm <= 0.0) OR
   (rTimK <= 0.0) OR (rCaseThickUm <= 0.0) OR (rPowerW < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜单位换算：面积 mm² → m²，厚度 µm → m
rAreaM2 := rDieAreaMm2 * DL_MM2_M2;
rDieM := rDieThickUm * DL_UM_M;
rTimM := rTimThickUm * DL_UM_M;
rCaseM := rCaseThickUm * DL_UM_M;

// 段 3｜三段串联热阻
rRDie := rDieM / (DL_K_SI * rAreaM2);
rRTim := rTimM / (rTimK * rAreaM2);
rRCase := rCaseM / (DL_K_CU * rAreaM2);
rRjc := rRDie + rRTim + rRCase;

// 段 4｜结温（壳温为实测接触面温度，非环境温度）
rTjC := rCaseTempC + rPowerW * rRjc;
bOverTemp := (rTjC > DL_TJ_MAX);

FC_DL_PkgThetaJcCalc := TRUE;
END_FUNCTION
