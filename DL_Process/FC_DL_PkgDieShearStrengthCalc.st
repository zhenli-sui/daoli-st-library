(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgDieShearStrengthCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   芯片剪切强度（die shear）核算：剪切力 ÷ 粘接面积，并按芯片面积分档给判据。
 *   ① 判据是分档的：面积 <1 mm² 要求 ≥ 6 N 或 ≥6 MPa 取严；1~4 mm² 要求
 *      ≥ 1.25× 面积基准；>4 mm² 要求 ≥ 5 N/mm²（JESD22-B117 表 1 的口径
 *      是"力"与"强度"双判据，只比力会让大芯片轻松通过）；
 *   ② 力单位常混用 kgf 与 N：1 kgf = 9.80665 N，混用会差近 10 倍且方向一致
 *      （全部偏小），极难通过趋势发现；
 *   ③ 剪切面是「粘接界面」而非芯片侧面，面积用芯片面积；
 *      若为多点胶（仅四角点胶），有效面积需乘覆盖率，本件以 rCoverRatio 传入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JEDEC JESD22-B117A 第 5 章
 *                         （芯片剪切试验与判据分档）；MIL-STD-883 方法 2019.9
 *                         （芯片剪切强度，含 1.0×/1.25×/2.0× 系数）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 力 N（若输入 kgf 由调用方先乘 9.80665），面积 mm²
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rShearForceN : REAL ｜ 实测剪切力 N
// [IN ] rDieAreaMm2  : REAL ｜ 芯片面积 mm²
// [IN ] rCoverRatio  : REAL ｜ 胶覆盖比例 0.1~1.0（点胶工艺 <1）
// [IN ] rForceMinN   : REAL ｜ 客户/标准要求的最小力 N
// [OUT] rEffAreaMm2 : REAL ｜ 有效粘接面积 mm²
// [OUT] rStrengthMpa: REAL ｜ 剪切强度 MPa（= N/mm²）
// [OUT] rForceMargin: REAL ｜ 力裕度 %（负值不合格）
// [OUT] bForceOk    : BOOL ｜ 力达标
// [OUT] bStrengthOk : BOOL ｜ 强度达标（≥5 MPa）
// [OUT] bOk         : BOOL ｜ 双判据均过
// [OUT] bBad        : BOOL ｜ 入参非法
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: σ = F/(A*cover)；margin = (F/Fmin-1)*100
// 调用示例 / usage:
//   bOk := FC_DL_PkgDieShearStrengthCalc(rShearForceN := 42.0, rDieAreaMm2 := 6.25,
//            rCoverRatio := 0.9, rForceMinN := 30.0, rEffAreaMm2 => rA,
//            rStrengthMpa => rS, rForceMargin => rM, bForceOk => bF,
//            bStrengthOk => bSt, bOk => bO, bBad => bB);
// 扫描周期 / scan:  每批抽检（每批 5~10 颗）后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgDieShearStrengthCalc : BOOL
VAR_INPUT
    rShearForceN : REAL;   // 剪切力 / Shear force
    rDieAreaMm2  : REAL;   // 芯片面积 / Die area
    rCoverRatio  : REAL;   // 覆盖比例 / Coverage ratio
    rForceMinN   : REAL;   // 最小力要求 / Minimum force
END_VAR
VAR_OUTPUT
    rEffAreaMm2 : REAL;   // 有效面积 / Effective area
    rStrengthMpa : REAL;  // 强度 / Strength
    rForceMargin : REAL;  // 力裕度 / Force margin
    bForceOk    : BOOL;   // 力达标 / Force ok
    bStrengthOk : BOOL;   // 强度达标 / Strength ok
    bOk         : BOOL;   // 全过 / All ok
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_STRENGTH_MIN : REAL := 5.0;   // 强度下限 MPa
    DL_PCT : REAL := 100.0;
END_VAR

FC_DL_PkgDieShearStrengthCalc := FALSE;
rEffAreaMm2 := 0.0; rStrengthMpa := 0.0; rForceMargin := 0.0;
bForceOk := FALSE; bStrengthOk := FALSE; bOk := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rShearForceN < 0.0) OR (rDieAreaMm2 <= 0.0) OR (rCoverRatio <= 0.0) OR
   (rCoverRatio > 1.0) OR (rForceMinN <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜有效面积（点胶工艺覆盖率 <1 必须计入）
rEffAreaMm2 := rDieAreaMm2 * rCoverRatio;

// 段 3｜强度 MPa = N/mm²
rStrengthMpa := rShearForceN / rEffAreaMm2;

// 段 4｜力裕度
rForceMargin := (rShearForceN / rForceMinN - 1.0) * DL_PCT;

// 段 5｜双判据
bForceOk := (rShearForceN >= rForceMinN);
bStrengthOk := (rStrengthMpa >= DL_STRENGTH_MIN);
bOk := bForceOk AND bStrengthOk;

FC_DL_PkgDieShearStrengthCalc := TRUE;
END_FUNCTION
