(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltCrystMetastableWidthCalc
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 介稳区宽度与过饱和度裕度计算，用于判断是否会爆发晶核。三个出口：
 *                         ① 过饱和比 S——溶液质量分数除以该温度下的饱和质量分数；
 *                         ② 介稳区宽度（K）——按经验式 MSZW = 15 x sqrt(降温速率) 求基准，
 *                            再按晶种率线性折减（晶种越多，可用的介稳区越窄）；
 *                         ③ 晶核爆发指数——把「当前浓度相当于多少 K 的过冷度」除以介稳区
 *                            宽度，指数 >= 1 即表示已越过介稳区，必然自发成核。
 *                         折算方式：沿溶解度曲线的局部斜率把浓度差换成等效过冷度，
 *                         dT_eq = (C - Cs) / (dCs/dT)。这一口径比直接用 S 更贴近现场，
 *                         因为 NaCl 系溶解度曲线很平，S 只有 1.04 时等效过冷度已有 7 K 以上。
 *                         工艺背景：真空制盐靠蒸发而非降温产生过饱和，一旦越过介稳区，
 *                         晶核在几分钟内爆发，产品粒度立刻从 0.5 mm 掉到 0.2 mm，
 *                         且细晶会带走大量母液、堵塞淘洗腿。故本件是结晶器操作窗口的核心件。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 温度 [℃] ｜ 质量分数 [%] ｜ 降温速率 [K/h] ｜ 晶种率 [%]
 *                         过饱和比 [-] ｜ 介稳区宽度 [K] ｜ 指数 [-]
 * 手算算例 (Example)    : 温度 60 ℃，溶液质量分数 34.0 %，降温速率 2.0 K/h，晶种率 3.0 %
 *                         ① 该温度饱和质量分数 = 26.28 + 0.181 x (60 - 25) = 26.28 + 6.335
 *                            = 32.6150 %
 *                         ② 过饱和比 = 34.0 / 32.6150 = 1.042465
 *                         ③ 等效过冷度 = (34.0 - 32.6150) / 0.181 = 1.3850 / 0.181 = 7.651934 K
 *                         ④ 介稳区基准 = 15.0 x SQRT(2.0) = 15.0 x 1.414214 = 21.213203 K
 *                         ⑤ 晶种折减后宽度 = 21.213203 x (1 - 3.0 / 100) = 20.576807 K
 *                         ⑥ 晶核爆发指数 = 7.651934 / 20.576807 = 0.371872 < 1.0
 *                            → 处于介稳区内，不会自发成核，bValid = TRUE
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算即置 bValid = FALSE，并把
 *                         三个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个浮点入参 ∪ 8 个本拍中间量 ∪ 3 个出口量，
 *                         不可信时三个出口全部改写 0.0；R22 意图量先全部算完再统一裁决，
 *                         出口只在末尾单点写；R4 除零保护——三个分母（饱和质量分数、
 *                         溶解度斜率、介稳区宽度）均先过 ABS(...) > EPS 闸，SQRT 限正；
 *                         R23 头注 6 组数字已脚本复算，逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F5 族 3/4
 *============================================================================*)
FUNCTION FC_DL_SaltCrystMetastableWidthCalc : BOOL
METHOD mS4Probe : BOOL
VAR_INPUT
    fTempC       : REAL := 60.0;   // 母液温度 [℃] / Mother liquor temperature [degC]
    fConcPct     : REAL := 34.0;   // 溶液质量分数 [%] / Solution mass fraction [percent]
    fCoolRateKh  : REAL := 2.0;    // 降温速率 [K/h] / Cooling rate [K/h]
    fSeedLoadPct : REAL := 3.0;    // 晶种率 [%] / Seed load [percent]
END_VAR
VAR_OUTPUT
    fSuperSatRatio     : REAL;   // 过饱和比 [-] / Supersaturation ratio
    fMetastableWidthK  : REAL;   // 介稳区宽度 [K] / Metastable zone width [K]
    fNucleationIndex   : REAL;   // 晶核爆发指数 [-] / Nucleation index
    bValid             : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fCsTmp     : REAL := 0.0;   // 该温度饱和质量分数 [%] / Saturated mass fraction [percent]
    _fSTmp      : REAL := 0.0;   // 过饱和比意图 [-] / Supersaturation intent
    _fDtEqTmp   : REAL := 0.0;   // 等效过冷度意图 [K] / Equivalent subcooling intent [K]
    _fBaseTmp   : REAL := 0.0;   // 介稳区基准宽度 [K] / Base metastable width [K]
    _fMszwTmp   : REAL := 0.0;   // 折减后介稳区宽度意图 [K] / Reduced metastable width intent [K]
    _fIdxTmp    : REAL := 0.0;   // 晶核爆发指数意图 [-] / Nucleation index intent
    _fSeedFac   : REAL := 0.0;   // 晶种折减因子 [-] / Seed reduction factor
    _fCoolTmp   : REAL := 0.0;   // 降温速率钳位后取值 [K/h] / Clamped cooling rate [K/h]
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_MSW_CS25    : REAL := 26.28;    // 25 ℃ 饱和 NaCl 质量分数 [%] / Saturated mass fraction at 25 degC [percent]
    DL_MSW_CSSLOPE : REAL := 0.181;    // 饱和质量分数温度斜率 [%/℃] / Solubility temperature slope [percent/degC]
    DL_MSW_TREF    : REAL := 25.0;     // 溶解度曲线参考温度 [℃] / Solubility reference temperature [degC]
    DL_MSW_MZ_A    : REAL := 15.0;     // 介稳区经验式系数 A [K] / Metastable empirical coefficient A [K]
    DL_MSW_COOLMAX : REAL := 20.0;     // 降温速率钳位上限 [K/h] / Cooling rate clamp ceiling [K/h]
    DL_MSW_SEEDMAX : REAL := 50.0;     // 晶种率上限 [%] / Seed load ceiling [percent]
    DL_MSW_CONC_MAX: REAL := 40.0;     // 溶液质量分数上限 [%] / Mass fraction ceiling [percent]
    DL_MSW_T_MIN   : REAL := 0.0;      // 温度下限 [℃] / Temperature floor [degC]
    DL_MSW_T_MAX   : REAL := 110.0;    // 温度上限 [℃] / Temperature ceiling [degC]
    DL_MSW_EPS     : REAL := 1.0E-6;   // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信介稳区指标不得进成核联锁，R19） ------------*)
fSuperSatRatio    := 0.0;                           // 过饱和比安全值 [-] / Safe supersaturation
fMetastableWidthK := 0.0;                           // 介稳区宽度安全值 [K] / Safe metastable width
fNucleationIndex  := 0.0;                           // 成核指数安全值 [-] / Safe nucleation index
bValid            := FALSE;                         // 可信标志预置 FALSE
_fSTmp    := 0.0;                                   // 意图量安全初值 / Safe intent initialisation
_fMszwTmp := 0.0;
_fIdxTmp  := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fTempC <> fTempC) OR (fConcPct <> fConcPct)
            OR (fCoolRateKh <> fCoolRateKh) OR (fSeedLoadPct <> fSeedLoadPct)))
         AND (NOT (((fTempC - fTempC) <> (fTempC - fTempC))
                OR ((fConcPct - fConcPct) <> (fConcPct - fConcPct))
                OR ((fCoolRateKh - fCoolRateKh) <> (fCoolRateKh - fCoolRateKh))
                OR ((fSeedLoadPct - fSeedLoadPct) <> (fSeedLoadPct - fSeedLoadPct))));

(*--- 段 3｜组态域闸：温度/浓度在物理区间、降温速率为正、晶种率在 [0,50] ------*)
_bDom := (fTempC >= DL_MSW_T_MIN) AND (fTempC <= DL_MSW_T_MAX)
         AND (fConcPct > 0.0) AND (fConcPct <= DL_MSW_CONC_MAX)
         AND (fCoolRateKh > 0.0) AND (fCoolRateKh <= DL_MSW_COOLMAX)
         AND (fSeedLoadPct >= 0.0) AND (fSeedLoadPct < DL_MSW_SEEDMAX)
         AND (DL_MSW_CSSLOPE > DL_MSW_EPS)
         AND (DL_MSW_MZ_A > DL_MSW_EPS);

(*--- 段 4｜意图量计算：饱和度 → 等效过冷度 → 介稳区 → 成核指数（不写出口） --*)
IF _bFin AND _bDom THEN
    _fCsTmp := DL_MSW_CS25 + DL_MSW_CSSLOPE * (fTempC - DL_MSW_TREF);   // 饱和质量分数 [%]
    IF _fCsTmp > DL_MSW_EPS THEN
        _fSTmp := fConcPct / _fCsTmp;                                   // 过饱和比 [-]（分母已闸）
    ELSE
        _fSTmp := 0.0;
    END_IF
    _fDtEqTmp := (fConcPct - _fCsTmp) / DL_MSW_CSSLOPE;                 // 等效过冷度 [K]（斜率为常量正数）

    (* 降温速率参与开方前先钳到 (0, 上限]，保证 SQRT 定义域 *)
    _fCoolTmp := fCoolRateKh;
    IF _fCoolTmp > DL_MSW_COOLMAX THEN
        _fCoolTmp := DL_MSW_COOLMAX;
    END_IF
    IF _fCoolTmp > DL_MSW_EPS THEN
        _fBaseTmp := DL_MSW_MZ_A * SQRT(_fCoolTmp);                     // 介稳区基准宽度 [K]
    ELSE
        _fBaseTmp := 0.0;
    END_IF
    _fSeedFac := 1.0 - fSeedLoadPct / 100.0;                            // 晶种折减因子 [-]
    IF _fSeedFac < 0.0 THEN
        _fSeedFac := 0.0;                                               // 下限钳位
    END_IF
    _fMszwTmp := _fBaseTmp * _fSeedFac;                                 // 折减后宽度 [K]

    IF _fMszwTmp > DL_MSW_EPS THEN
        _fIdxTmp := _fDtEqTmp / _fMszwTmp;                              // 成核指数 [-]（分母已闸）
    ELSE
        _fIdxTmp := 0.0;
    END_IF
    IF _fIdxTmp < 0.0 THEN
        _fIdxTmp := 0.0;                                                // 欠饱和时指数取零（无成核驱动）
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fCsTmp <> _fCsTmp) OR (_fSTmp <> _fSTmp) OR (_fDtEqTmp <> _fDtEqTmp)
             OR (_fBaseTmp <> _fBaseTmp) OR (_fMszwTmp <> _fMszwTmp) OR (_fIdxTmp <> _fIdxTmp)
             OR (_fSeedFac <> _fSeedFac) OR (_fCoolTmp <> _fCoolTmp)))
            AND (NOT (((_fCsTmp - _fCsTmp) <> (_fCsTmp - _fCsTmp))
                   OR ((_fSTmp - _fSTmp) <> (_fSTmp - _fSTmp))
                   OR ((_fDtEqTmp - _fDtEqTmp) <> (_fDtEqTmp - _fDtEqTmp))
                   OR ((_fBaseTmp - _fBaseTmp) <> (_fBaseTmp - _fBaseTmp))
                   OR ((_fMszwTmp - _fMszwTmp) <> (_fMszwTmp - _fMszwTmp))
                   OR ((_fIdxTmp - _fIdxTmp) <> (_fIdxTmp - _fIdxTmp))
                   OR ((_fSeedFac - _fSeedFac) <> (_fSeedFac - _fSeedFac))
                   OR ((_fCoolTmp - _fCoolTmp) <> (_fCoolTmp - _fCoolTmp))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin THEN
    fSuperSatRatio    := _fSTmp;                    // 过饱和比唯一写点 [-] / Single supersaturation write
    fMetastableWidthK := _fMszwTmp;                 // 介稳区宽度唯一写点 [K] / Single width write
    fNucleationIndex  := _fIdxTmp;                  // 成核指数唯一写点 [-] / Single index write
    bValid            := TRUE;                      // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fSuperSatRatio    := 0.0;                       // 不可信：维持安全值 / Untrusted: keep the safe value
    fMetastableWidthK := 0.0;
    fNucleationIndex  := 0.0;
    bValid            := FALSE;
END_IF
FC_DL_SaltCrystMetastableWidthCalc := bValid;        // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
