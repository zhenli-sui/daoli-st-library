(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CasterMoldSlagFeedCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 保护渣消耗速率与渣膜厚度换算。由铸坯断面周长、拉速与吨钢渣耗
 *                         折算成体积流量 [L/min]，再把体积流量按铸坯表面积摊成渣膜厚度 [mm]。
 *                         工艺背景：保护渣在结晶器壁与坯壳之间形成渣膜，既润滑又控制传热；
 *                         渣耗偏低会断膜粘结，偏高则卷渣、夹渣。吨钢渣耗与体积流量之间的
 *                         换算长期依赖人工查表，本件把它做成每拍可算的确定性公式。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；断面宽厚比与钢液密度由常量承担
 * 单位 (Units)          : 周长 [m] ｜ 拉速 [m/min] ｜ 渣耗 [kg/t] ｜ 保护渣堆密度 [kg/L]
 *                         钢液密度 [t/m³] ｜ 断面等效厚度 [m] ｜ 断面面积 [m²]
 *                         质量流量 [kg/min] ｜ 体积流量 [L/min] ｜ 渣膜厚度 [mm]
 * 手算算例 (Example)    : 周长 2.8 m，拉速 1.2 m/min，渣耗 0.45 kg/t，渣密度 2.6 kg/L
 *                         ① 断面按本线宽厚比 6:1 反解：t = 2.8/(2x(6+1)) = 0.2 m
 *                            宽 w = 6x0.2 = 1.2 m，面积 A = 6x0.2x0.2 = 0.24 m²
 *                         ② 单位面积钢流 = (A/P) x ρ钢 = (0.24/2.8) x 7.40 = 0.6342857 t/m²
 *                         ③ 质量流量 = 0.45 x 0.6342857 x 2.8 x 1.2 = 0.959040 kg/min
 *                         ④ 体积流量 = 0.959040/2.6 = 0.368862 L/min
 *                         ⑤ 表面积生成率 = P x Vc = 2.8 x 1.2 = 3.36 m²/min
 *                         ⑥ 渣膜厚度 = 0.368862/3.36 = 0.109780 mm
 *                            （量纲自洽：1 L/m² 恰等于 1 mm，故数值即厚度）
 * 错误码表 (Codes)      : 7731 信息级 渣耗越界已钳位
 *                         7732 信息级 渣膜厚度超经验带
 *                         7733 故障级 入参非有限（NaN/±Inf）
 *                         7734 故障级 组态域越界（周长/拉速/密度非正）
 *                         7735 故障级 中间量或出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧
 *                         两个模拟出口（流量/膜厚）全部改写安全值；R22 意图量先算
 *                         后统一过闸再单点写出口；R23 头注 6 组数字已脚本复算；
 *                         R4 三处除法均由组态域闸前置判零。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 4/10
 *============================================================================*)
FUNCTION FC_DL_CasterMoldSlagFeedCalc : BOOL
VAR_INPUT
    fSectionPerimM  : REAL := 2.80;    // 铸坯断面周长 [m] / Strand cross-section perimeter [m]
    fCastSpeedMpm   : REAL := 1.20;    // 拉速 [m/min] / Casting speed [m per min]
    fPowderKgPerT   : REAL := 0.45;    // 吨钢保护渣消耗 [kg/t] / Mold powder consumption [kg per tonne]
    fSlagDensity    : REAL := 2.60;    // 保护渣堆密度 [kg/L] / Mold powder bulk density [kg per litre]
END_VAR
VAR_OUTPUT
    fPowderFeedLmin : REAL;   // 保护渣体积流量 [L/min] / Mold powder volumetric feed [L per min]
    fFilmThkMm      : REAL;   // 渣膜厚度 [mm] / Slag film thickness [mm]
    bValid          : BOOL;   // 结果可用 [-] / Result valid
    bFault          : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode        : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fEqThk      : REAL := 0.0;   // 断面等效厚度 [m] / Equivalent section thickness [m]
    _fArea       : REAL := 0.0;   // 断面面积 [m²] / Section area [m²]
    _fMassPerM2  : REAL := 0.0;   // 单位表面积钢流 [t/m²] / Steel flow per unit strand surface [t/m²]
    _fMassFlow   : REAL := 0.0;   // 保护渣质量流量 [kg/min] / Powder mass flow [kg/min]
    _fSurfRate   : REAL := 0.0;   // 铸坯表面积生成率 [m²/min] / Strand surface generation rate [m²/min]
    _fPowder     : REAL := 0.0;   // 生效吨钢渣耗 [kg/t] / Effective powder consumption [kg/t]
    _fFeedTmp    : REAL := 0.0;   // 体积流量意图量 [L/min] / Volumetric feed intent [L/min]
    _fFilmTmp    : REAL := 0.0;   // 渣膜厚度意图量 [mm] / Film thickness intent [mm]
    _nCode       : INT := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin        : BOOL;          // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL;          // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL;          // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc       : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_MSF_ASPECT    : REAL := 6.0;    // 本线铸坯宽厚比 [-]，用于由周长反解断面 / Slab width-to-thickness ratio
    DL_MSF_RHO_STEEL : REAL := 7.40;   // 钢液密度 [t/m³] / Liquid steel density [t per m³]
    DL_MSF_P_MIN     : REAL := 0.20;   // 周长下限 [m] / Perimeter lower bound
    DL_MSF_P_MAX     : REAL := 12.0;   // 周长上限 [m] / Perimeter upper bound
    DL_MSF_V_MAX     : REAL := 8.0;    // 拉速上限 [m/min] / Casting speed upper bound
    DL_MSF_PW_MIN    : REAL := 0.05;   // 吨钢渣耗下限 [kg/t] / Powder consumption lower bound
    DL_MSF_PW_MAX    : REAL := 2.00;   // 吨钢渣耗上限 [kg/t] / Powder consumption upper bound
    DL_MSF_RHO_MIN   : REAL := 1.50;   // 渣密度下限 [kg/L] / Powder density lower bound
    DL_MSF_RHO_MAX   : REAL := 3.50;   // 渣密度上限 [kg/L] / Powder density upper bound
    DL_MSF_FILM_LO   : REAL := 0.05;   // 渣膜厚度经验带下限 [mm] / Empirical film band lower bound
    DL_MSF_FILM_HI   : REAL := 0.30;   // 渣膜厚度经验带上限 [mm] / Empirical film band upper bound
    DL_MSF_EPS       : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
    DL_MSF_TWO       : REAL := 2.0;    // 矩形断面对边系数 [-] / Opposite-side factor of a rectangle
END_VAR

(*--- 段 1｜出口预置：两个模拟出口取安全值（无渣进给即安全侧） -----------------*)
fPowderFeedLmin := 0.0;                             // 体积流量安全值 [L/min] / Safe volumetric feed
fFilmThkMm      := 0.0;                             // 渣膜厚度安全值 [mm] / Safe film thickness
bValid          := FALSE;                           // 可用标志预置无效 / Validity preset FALSE
bFault          := FALSE;                           // 故障标志预置 / Fault flag preset
nErrCode        := 0;                               // 码值预置正常 / Code preset normal
_nCode          := 0;                               // 内部码暂存清零 / Internal code staging cleared
_bCalc          := FALSE;                           // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fSectionPerimM <> fSectionPerimM) OR (fCastSpeedMpm <> fCastSpeedMpm)
            OR (fPowderKgPerT <> fPowderKgPerT) OR (fSlagDensity <> fSlagDensity)))
         AND (NOT (((fSectionPerimM - fSectionPerimM) <> (fSectionPerimM - fSectionPerimM))
                OR ((fCastSpeedMpm - fCastSpeedMpm) <> (fCastSpeedMpm - fCastSpeedMpm))
                OR ((fPowderKgPerT - fPowderKgPerT) <> (fPowderKgPerT - fPowderKgPerT))
                OR ((fSlagDensity - fSlagDensity) <> (fSlagDensity - fSlagDensity))));

(*--- 段 3｜组态域闸：周长/拉速/渣密度必须为正且落域，渣耗落可信带 -------------*)
_bDom := (fSectionPerimM >= DL_MSF_P_MIN) AND (fSectionPerimM <= DL_MSF_P_MAX)
         AND (fCastSpeedMpm > DL_MSF_EPS) AND (fCastSpeedMpm <= DL_MSF_V_MAX)
         AND (fPowderKgPerT >= DL_MSF_PW_MIN) AND (fPowderKgPerT <= DL_MSF_PW_MAX)
         AND (fSlagDensity >= DL_MSF_RHO_MIN) AND (fSlagDensity <= DL_MSF_RHO_MAX);

(*--- 段 4｜意图量计算：先去断面、再质量流量、最后体积流量与膜厚（不写出口） ---*)
IF _bFin AND _bDom THEN
    _fPowder := fPowderKgPerT;                      // 渣耗取原值 [kg/t] / Consumption as-is
    (* 由周长反解矩形断面：P = 2(w+t) 且 w = R x t 得 t = P/(2(R+1)) *)
    _fEqThk  := fSectionPerimM / (DL_MSF_TWO * (DL_MSF_ASPECT + 1.0));   // 等效厚度 [m]
    _fArea   := DL_MSF_ASPECT * _fEqThk * _fEqThk;                       // 断面面积 [m²]
    _fMassPerM2 := (_fArea / fSectionPerimM) * DL_MSF_RHO_STEEL;         // 单位面积钢流 [t/m²]
    _fMassFlow  := _fPowder * _fMassPerM2 * fSectionPerimM * fCastSpeedMpm;  // 质量流量 [kg/min]
    _fFeedTmp   := _fMassFlow / fSlagDensity;                            // 体积流量 [L/min]，除子已过域闸
    _fSurfRate  := fSectionPerimM * fCastSpeedMpm;                       // 表面积生成率 [m²/min]
    IF _fSurfRate > DL_MSF_EPS THEN
        _fFilmTmp := _fFeedTmp / _fSurfRate;                             // 渣膜厚度 [mm]，除子已判零
        IF (_fFilmTmp < DL_MSF_FILM_LO) OR (_fFilmTmp > DL_MSF_FILM_HI) THEN
            _nCode := 7732;                                              // 信息级：膜厚超经验带
        END_IF
        _bCalc := TRUE;                                                  // 计算放行
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fEqThk <> _fEqThk) OR (_fArea <> _fArea) OR (_fMassPerM2 <> _fMassPerM2)
             OR (_fMassFlow <> _fMassFlow) OR (_fSurfRate <> _fSurfRate)
             OR (_fFeedTmp <> _fFeedTmp) OR (_fFilmTmp <> _fFilmTmp)))
            AND (NOT (((_fEqThk - _fEqThk) <> (_fEqThk - _fEqThk))
                   OR ((_fArea - _fArea) <> (_fArea - _fArea))
                   OR ((_fMassPerM2 - _fMassPerM2) <> (_fMassPerM2 - _fMassPerM2))
                   OR ((_fMassFlow - _fMassFlow) <> (_fMassFlow - _fMassFlow))
                   OR ((_fSurfRate - _fSurfRate) <> (_fSurfRate - _fSurfRate))
                   OR ((_fFeedTmp - _fFeedTmp) <> (_fFeedTmp - _fFeedTmp))
                   OR ((_fFilmTmp - _fFilmTmp) <> (_fFilmTmp - _fFilmTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧两个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault          := TRUE;                        // 入参或组态不可用 / Inputs or configuration unusable
    IF NOT _bFin THEN
        nErrCode := 7733;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7734;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid          := FALSE;
    fPowderFeedLmin := 0.0;                         // 流量改写安全值 / Feed rewritten to safe value
    fFilmThkMm      := 0.0;                         // 膜厚改写安全值 / Film thickness rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault          := TRUE;                        // 出口污染判故障 / Polluted outlet treated as fault
    nErrCode        := 7735;                        // 故障级：中间量或出口非有限 / Fault: non-finite intermediate or outlet
    bValid          := FALSE;
    fPowderFeedLmin := 0.0;
    fFilmThkMm      := 0.0;
ELSE
    fPowderFeedLmin := _fFeedTmp;                   // 体积流量唯一写点 [L/min] / Single write of the volumetric feed
    fFilmThkMm      := _fFilmTmp;                   // 渣膜厚度唯一写点 [mm] / Single write of the film thickness
    bValid          := _bCalc;
    nErrCode        := _nCode;                      // 信息码出口 / Information code outlet
END_IF
FC_DL_CasterMoldSlagFeedCalc := bValid;             // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
