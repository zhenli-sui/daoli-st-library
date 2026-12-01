(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltCrystMagmaDensityCalc
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 盐浆（晶浆）密度与固含量的互算。以两相混合的体积可加性为模型：
 *                         盐浆密度 = 固相体积分数 x 晶体密度 + 液相体积分数 x 母液密度，
 *                         反解出固相体积分数后即可换算出固含量与母液饱和度。三个出口：
 *                         ① 固相体积分数（%vol）——结晶器悬浮密度控制的直接指标；
 *                         ② 固含量（g/L）——每升盐浆中的晶体质量，排料量与淘洗水配比的依据；
 *                         ③ 母液饱和度（%）——由母液密度反推 NaCl 质量分数，再比对温度相关的
 *                            饱和溶解度，判断母液是欠饱和（会溶晶）还是过饱和（会爆发成核）。
 *                         母液密度与 NaCl 质量分数的经验关系取 1000 + 7.65 x Cm（Cm 为质量
 *                         分数百分数）；NaCl 溶解度温度修正取 26.28 + 0.181 x (T - 25) %。
 *                         工艺背景：真空制盐的结晶器靠悬浮密度维持晶体流化，密度低于
 *                         1250 kg/m³ 晶体就沉积堵管，高于 1400 kg/m³ 循环泵电流会顶到极限，
 *                         故固含率必须实时算准而不是靠人工取样。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 密度 [kg/m³] ｜ 温度 [℃] ｜ 体积分数 [%] ｜ 固含量 [g/L]
 *                         质量分数 [%] ｜ 饱和度 [%]
 * 手算算例 (Example)    : 盐浆密度 1290 kg/m³，温度 25 ℃，母液密度 1200 kg/m³，
 *                         晶体密度 2160 kg/m³
 *                         ① 固相体积分数 = (1290 - 1200) / (2160 - 1200) = 90 / 960 = 0.093750
 *                            → 9.3750 %vol
 *                         ② 固含量 = 0.093750 x 2160 = 202.5000 g/L
 *                         ③ 母液 NaCl 质量分数 = (1200 - 1000) / 7.65 = 26.1438 %
 *                         ④ 25 ℃ 饱和质量分数 = 26.28 + 0.181 x (25 - 25) = 26.2800 %
 *                         ⑤ 母液饱和度 = 26.1438 / 26.2800 x 100 = 99.4817 %
 *                         ⑥ 三项均可算且落在物理区间 → bValid = TRUE
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算即置 bValid = FALSE，并把
 *                         三个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个浮点入参 ∪ 6 个本拍中间量 ∪ 3 个出口量，
 *                         不可信时三个出口全部改写 0.0；R22 意图量先全部算完再统一裁决，
 *                         出口只在末尾单点写；R4 除零保护——分母 (晶体密度 - 母液密度) 与
 *                         饱和溶解度均先过 ABS(...) > EPS 闸，固相体积分数再钳到 [0, 1]；
 *                         R23 头注 6 组数字已脚本复算，逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F5 族 1/4
 *============================================================================*)
FUNCTION FC_DL_SaltCrystMagmaDensityCalc : BOOL
VAR_INPUT
    fDensityKgM3      : REAL := 1290.0;   // 盐浆密度 [kg/m³] / Magma density [kg/m3]
    fTempC            : REAL := 25.0;     // 母液温度 [℃] / Mother liquor temperature [degC]
    fLiquorDensityKgM3: REAL := 1200.0;   // 母液密度 [kg/m³] / Mother liquor density [kg/m3]
    fCrystalDensityKgM3: REAL := 2160.0;  // 晶体密度 [kg/m³] / Crystal density [kg/m3]
END_VAR
VAR_OUTPUT
    fSolidVolPct    : REAL;   // 固相体积分数 [%] / Solid volume fraction [percent]
    fSolidGL        : REAL;   // 固含量 [g/L] / Solid content [g/L]
    fSaturationPct  : REAL;   // 母液饱和度 [%] / Mother liquor saturation [percent]
    bValid          : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fPhiTmp    : REAL := 0.0;   // 固相体积分数意图（0~1）[-] / Solid volume fraction intent
    _fVolTmp    : REAL := 0.0;   // 固相体积分数意图（%）[%] / Solid volume fraction intent in percent
    _fGlTmp     : REAL := 0.0;   // 固含量意图 [g/L] / Solid content intent [g/L]
    _fCmTmp     : REAL := 0.0;   // 母液 NaCl 质量分数 [%] / NaCl mass fraction in the liquor [percent]
    _fCsTmp     : REAL := 0.0;   // 该温度饱和质量分数 [%] / Saturated mass fraction at this temperature [percent]
    _fSatTmp    : REAL := 0.0;   // 母液饱和度意图 [%] / Saturation intent [percent]
    _fDenTmp    : REAL := 0.0;   // 分母暂存 [kg/m³] / Denominator staging [kg/m3]
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_MDC_BASE     : REAL := 1000.0;  // 母液密度基线 [kg/m³] / Liquor density baseline [kg/m3]
    DL_MDC_SLOPE    : REAL := 7.65;    // 密度-质量分数斜率 [kg/m³ per %] / Density-to-mass-fraction slope
    DL_MDC_CS25     : REAL := 26.28;   // 25 ℃ 饱和 NaCl 质量分数 [%] / Saturated NaCl mass fraction at 25 degC [percent]
    DL_MDC_CSSLOPE  : REAL := 0.181;   // 饱和质量分数温度斜率 [%/℃] / Solubility temperature slope [percent/degC]
    DL_MDC_TREF     : REAL := 25.0;    // 溶解度曲线参考温度 [℃] / Solubility reference temperature [degC]
    DL_MDC_LIQ_MIN  : REAL := 1000.0;  // 母液密度下限 [kg/m³] / Liquor density floor [kg/m3]
    DL_MDC_LIQ_MAX  : REAL := 1400.0;  // 母液密度上限 [kg/m³] / Liquor density ceiling [kg/m3]
    DL_MDC_CRY_MIN  : REAL := 1900.0;  // 晶体密度下限 [kg/m³] / Crystal density floor [kg/m3]
    DL_MDC_CRY_MAX  : REAL := 2500.0;  // 晶体密度上限 [kg/m³] / Crystal density ceiling [kg/m3]
    DL_MDC_MAG_MAX  : REAL := 1600.0;  // 盐浆密度上限 [kg/m³] / Magma density ceiling [kg/m3]
    DL_MDC_T_MIN    : REAL := 0.0;     // 温度下限 [℃] / Temperature floor [degC]
    DL_MDC_T_MAX    : REAL := 110.0;   // 温度上限 [℃] / Temperature ceiling [degC]
    DL_MDC_EPS      : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信固含率不得进排料联锁，R19） ----------------*)
fSolidVolPct   := 0.0;                              // 体积分数安全值 [%] / Safe volume fraction
fSolidGL       := 0.0;                              // 固含量安全值 [g/L] / Safe solid content
fSaturationPct := 0.0;                              // 饱和度安全值 [%] / Safe saturation
bValid         := FALSE;                            // 可信标志预置 FALSE
_fVolTmp := 0.0;                                    // 意图量安全初值 / Safe intent initialisation
_fGlTmp  := 0.0;
_fSatTmp := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fDensityKgM3 <> fDensityKgM3) OR (fTempC <> fTempC)
            OR (fLiquorDensityKgM3 <> fLiquorDensityKgM3)
            OR (fCrystalDensityKgM3 <> fCrystalDensityKgM3)))
         AND (NOT (((fDensityKgM3 - fDensityKgM3) <> (fDensityKgM3 - fDensityKgM3))
                OR ((fTempC - fTempC) <> (fTempC - fTempC))
                OR ((fLiquorDensityKgM3 - fLiquorDensityKgM3) <> (fLiquorDensityKgM3 - fLiquorDensityKgM3))
                OR ((fCrystalDensityKgM3 - fCrystalDensityKgM3) <> (fCrystalDensityKgM3 - fCrystalDensityKgM3))));

(*--- 段 3｜组态域闸：三个密度在物理区间且盐浆必重于母液 ----------------------*)
_bDom := (fLiquorDensityKgM3 >= DL_MDC_LIQ_MIN) AND (fLiquorDensityKgM3 <= DL_MDC_LIQ_MAX)
         AND (fCrystalDensityKgM3 >= DL_MDC_CRY_MIN) AND (fCrystalDensityKgM3 <= DL_MDC_CRY_MAX)
         AND (fDensityKgM3 >= fLiquorDensityKgM3) AND (fDensityKgM3 <= DL_MDC_MAG_MAX)
         AND (fTempC >= DL_MDC_T_MIN) AND (fTempC <= DL_MDC_T_MAX)
         AND (DL_MDC_SLOPE > DL_MDC_EPS);

(*--- 段 4｜意图量计算：体积分数 → 固含量 → 母液质量分数 → 饱和度（不写出口） --*)
IF _bFin AND _bDom THEN
    _fDenTmp := fCrystalDensityKgM3 - fLiquorDensityKgM3;        // 分母 [kg/m³]（域闸已保证 > 0）
    IF ABS(_fDenTmp) > DL_MDC_EPS THEN
        _fPhiTmp := (fDensityKgM3 - fLiquorDensityKgM3) / _fDenTmp;   // 固相体积分数 [-]
    ELSE
        _fPhiTmp := 0.0;
    END_IF
    IF _fPhiTmp < 0.0 THEN
        _fPhiTmp := 0.0;                                        // 下限钳位 / Floor clamp
    END_IF
    IF _fPhiTmp > 1.0 THEN
        _fPhiTmp := 1.0;                                        // 上限钳位：体积分数不可能超过 1
    END_IF
    _fVolTmp := _fPhiTmp * 100.0;                               // 体积分数 [%]
    _fGlTmp  := _fPhiTmp * fCrystalDensityKgM3;                 // 固含量 [g/L]

    _fCmTmp  := (fLiquorDensityKgM3 - DL_MDC_BASE) / DL_MDC_SLOPE;        // 母液质量分数 [%]
    _fCsTmp  := DL_MDC_CS25 + DL_MDC_CSSLOPE * (fTempC - DL_MDC_TREF);    // 该温度饱和质量分数 [%]
    IF ABS(_fCsTmp) > DL_MDC_EPS THEN
        _fSatTmp := _fCmTmp / _fCsTmp * 100.0;                  // 饱和度 [%]（分母已闸）
    ELSE
        _fSatTmp := 0.0;
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fPhiTmp <> _fPhiTmp) OR (_fVolTmp <> _fVolTmp) OR (_fGlTmp <> _fGlTmp)
             OR (_fCmTmp <> _fCmTmp) OR (_fCsTmp <> _fCsTmp) OR (_fSatTmp <> _fSatTmp)))
            AND (NOT (((_fPhiTmp - _fPhiTmp) <> (_fPhiTmp - _fPhiTmp))
                   OR ((_fVolTmp - _fVolTmp) <> (_fVolTmp - _fVolTmp))
                   OR ((_fGlTmp - _fGlTmp) <> (_fGlTmp - _fGlTmp))
                   OR ((_fCmTmp - _fCmTmp) <> (_fCmTmp - _fCmTmp))
                   OR ((_fCsTmp - _fCsTmp) <> (_fCsTmp - _fCsTmp))
                   OR ((_fSatTmp - _fSatTmp) <> (_fSatTmp - _fSatTmp))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin THEN
    fSolidVolPct   := _fVolTmp;                     // 体积分数唯一写点 [%] / Single volume write
    fSolidGL       := _fGlTmp;                      // 固含量唯一写点 [g/L] / Single solid write
    fSaturationPct := _fSatTmp;                     // 饱和度唯一写点 [%] / Single saturation write
    bValid         := TRUE;                         // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fSolidVolPct   := 0.0;                          // 不可信：维持安全值 / Untrusted: keep the safe value
    fSolidGL       := 0.0;
    fSaturationPct := 0.0;
    bValid         := FALSE;
END_IF
FC_DL_SaltCrystMagmaDensityCalc := bValid;           // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
