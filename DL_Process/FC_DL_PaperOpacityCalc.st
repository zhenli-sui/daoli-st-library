(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperOpacityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 光学性能）
 * 功能 (Function)       : 涂布层遮盖力（不透明度）与总不透明度核算。遮盖靠散射，
 *                         散射靠"涂层厚度 × 散射系数"——不是靠涂布量本身。这里
 *                         必须走 Kubelka-Munk 双常数：无限厚反射率 R∞ = 1 + K/S −
 *                         √((K/S)² + 2K/S)，再按有限厚度修正到黑背衬反射率 R0，
 *                         不透明度 = R0/R∞。跳过 R∞ 直接用线性式（"涂布量越大越不
 *                         透明"）在薄涂区误差极大：薄涂时遮蔽随厚度近似线性上升，
 *                         厚涂时饱和，线性式恰好把饱和段算成继续上升，导致"再
 *                         加点量就能达标"的错误结论，实际加量只是浪费涂料。
 *                         原纸自身也有不透明度，两者叠加是透光相乘而非相加：
 *                         总不透明度 = 1 − (1−原纸)(1−涂层)，直接相加会超过 100%。
 *                         散射系数必须为正是硬条件——为 0 时 R∞ 无定义（纯吸收体
 *                         无论多厚都不遮盖），此时不是"算不出"而是"配方错了"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Kubelka-Munk 双常数理论、
 *                         ISO 2471 纸与纸板不透明度（背衬法）、TAPPI T425；
 *                         有限厚度修正与叠乘口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；用 SQRT/EXP 标准内建。
 * 接口约定 (Contract)   : 涂布量 g/m²，系数 m²/kg，不透明度 %。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCoatGsm        : REAL ｜ 涂布量 g/m²
// [IN   ] rScatterS       : REAL ｜ 涂层散射系数 S m²/kg（须 >0）
// [IN   ] rAbsorbK        : REAL ｜ 涂层吸收系数 K m²/kg（须 ≥0）
// [IN   ] rBaseOpacityPct : REAL ｜ 原纸不透明度 %
// [IN   ] rTargetOpacity  : REAL ｜ 成品不透明度目标 %
// [OUT  ] rKS            : REAL ｜ K/S 比 -
// [OUT  ] rRinf          : REAL ｜ 无限厚反射率 -
// [OUT  ] rCoatOpacityPct: REAL ｜ 涂层自身不透明度 %
// [OUT  ] rTotalOpacity  : REAL ｜ 成品不透明度 %
// [OUT  ] nLevel         : INT  ｜ 0 达标 1 不足 2 入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 成品不透明度 % : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   K/S = K/S；R∞ = 1 + K/S − √((K/S)² + 2K/S)
//   厚度指数 = EXP(−2×S×涂布量/1000)；R0 = R∞(1−指数)/(1−R∞²×指数)
//   涂层不透明度 = R0/R∞×100；总不透明度 = 1−(1−原纸)(1−涂层)
// 调用示例 / usage:
//   rO := FC_DL_PaperOpacityCalc(rCoatGsm := 22.0, rScatterS := 55.0, rAbsorbK := 4.0,
//           rBaseOpacityPct := 78.0, rTargetOpacity := 92.0,
//           rKS => rKs, rRinf => rRi, rCoatOpacityPct => rCo,
//           rTotalOpacity => rTo, nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（按卷抽检或配方便更时；30~60 s）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  SQRT/EXP 均为 IEC 标准内建，无平台扩展
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperOpacityCalc : REAL
VAR_INPUT
    rCoatGsm        : REAL;   // 涂布量 [g/m2] / Coat weight [g/m2]
    rScatterS       : REAL;   // 散射系数 [m2/kg] / Scattering coefficient [m2/kg]
    rAbsorbK        : REAL;   // 吸收系数 [m2/kg] / Absorption coefficient [m2/kg]
    rBaseOpacityPct : REAL;   // 原纸不透明度 [%] / Base sheet opacity [%]
    rTargetOpacity  : REAL;   // 目标不透明度 [%] / Target opacity [%]
END_VAR
VAR_OUTPUT
    rKS            : REAL;   // K/S [-] / K over S
    rRinf          : REAL;   // 无限厚反射率 [-] / Infinite reflectance
    rCoatOpacityPct: REAL;   // 涂层不透明度 [%] / Coating opacity [%]
    rTotalOpacity  : REAL;   // 成品不透明度 [%] / Total opacity [%]
    nLevel         : INT;    // 等级 / Level
    bBad           : BOOL;   // 非法 / Bad
END_VAR
VAR
    rSW   : REAL;   // 光学厚度 [-] / Optical thickness
    rExp  : REAL;   // 厚度指数 [-] / Thickness exponent
    rR0   : REAL;   // 黑背衬反射率 [-] / Reflectance over black
    rDen  : REAL;   // 分母 [-] / Denominator
    rBase : REAL;   // 原纸小数 [-] / Base fraction
    rCoat : REAL;   // 涂层小数 [-] / Coat fraction
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS  : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_TOL  : REAL := 1.0;      // 达标容差 [%] / Pass tolerance [%]
END_VAR

// 段 1｜预置
FC_DL_PaperOpacityCalc := -1.0;
rKS := 0.0;
rRinf := 0.0;
rCoatOpacityPct := 0.0;
rTotalOpacity := 0.0;
nLevel := 0;
bBad := FALSE;
rSW := 0.0;
rExp := 0.0;
rR0 := 0.0;
rDen := 0.0;
rBase := 0.0;
rCoat := 0.0;

// 段 2｜非有限拦截
IF NOT (rCoatGsm > -DL_BIG AND rCoatGsm < DL_BIG)
   OR NOT (rScatterS > -DL_BIG AND rScatterS < DL_BIG)
   OR NOT (rAbsorbK > -DL_BIG AND rAbsorbK < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rBaseOpacityPct > -DL_BIG AND rBaseOpacityPct < DL_BIG)
   OR NOT (rTargetOpacity > -DL_BIG AND rTargetOpacity < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF rCoatGsm <= DL_EPS THEN
    bBad := TRUE;   // 无涂层时不走遮盖计算（原纸不透明度已由入参给出）
    nLevel := 2;
    RETURN;
END_IF;
IF rScatterS <= DL_EPS THEN
    bBad := TRUE;   // 散射为零即纯吸收体，无论多厚都不遮盖，配方错
    nLevel := 2;
    RETURN;
END_IF;
IF rAbsorbK < 0.0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rBaseOpacityPct < 0.0) OR (rBaseOpacityPct > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜Kubelka-Munk：K/S 与无限厚反射率
rKS := rAbsorbK / rScatterS;
rRinf := 1.0 + rKS - SQRT(rKS * rKS + 2.0 * rKS);
IF (rRinf <= 0.0) OR (rRinf > 1.0) THEN
    bBad := TRUE;   // 反射率越出 (0,1] 说明系数口径反了（K、S 填反）
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜有限厚度修正（S 单位 m2/kg，乘涂布量 g/m2 须除 1000 得无量纲）
rSW := rScatterS * rCoatGsm / 1000.0;
rExp := EXP(-2.0 * rSW);
rDen := 1.0 - rRinf * rRinf * rExp;
IF rDen <= DL_EPS THEN
    bBad := TRUE;   // 分母趋零（极端厚涂），改用 R∞ 即可
    nLevel := 2;
    RETURN;
END_IF;
rR0 := rRinf * (1.0 - rExp) / rDen;
rCoatOpacityPct := rR0 / rRinf * 100.0;
IF rCoatOpacityPct > 100.0 THEN
    rCoatOpacityPct := 100.0;   // 数值极限，非物理越界
END_IF;

// 段 6｜与原纸叠乘（透光相乘，不是相加）
rBase := rBaseOpacityPct / 100.0;
rCoat := rCoatOpacityPct / 100.0;
rTotalOpacity := (1.0 - (1.0 - rBase) * (1.0 - rCoat)) * 100.0;

// 段 7｜达标判定
IF rTotalOpacity < (rTargetOpacity - DL_TOL) THEN
    nLevel := 1;
END_IF;

FC_DL_PaperOpacityCalc := rTotalOpacity;
END_FUNCTION
