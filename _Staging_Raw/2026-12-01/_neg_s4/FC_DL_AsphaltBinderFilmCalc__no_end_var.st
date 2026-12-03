(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltBinderFilmCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 沥青膜厚度换算。由集料比表面积、有效沥青含量与沥青密度，
 *                         先算每千克集料上的沥青体积 [m³]，再除以比表面积得膜厚 [μm]。
 *                         工艺背景：沥青膜厚是混合料耐久性的第一解释量——膜太薄则老化快、
 *                         水稳差；膜太厚则自由沥青多、高温易车辙。膜厚无法直接测，只能由
 *                         比表面积与有效沥青量反算，而这里 m³ 到 μm 跨了 6 个数量级，
 *                         是本域最易出量纲事故的一步，故本件把换算系数写死并给算例。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 比表面积 [m²/kg] ｜ 有效沥青含量 [%]（占混合料总质量）
 *                         沥青密度 [kg/m³] ｜ 沥青体积 [m³/kg 集料] ｜ 膜厚 [μm]
 *                         集料质量基准 [kg] ｜ 米到微米换算 [μm/m]
 * 手算算例 (Example)    : 比表面积 4.5 m²/kg，有效沥青 4.9 %，沥青密度 1030 kg/m³
 *                         ① 每千克集料沥青质量 = 4.9/(100-4.9) = 4.9/95.1 = 0.0515247 kg
 *                         ② 每千克集料沥青体积 = 0.0515247/1030 = 5.00240E-05 m³
 *                         ③ 膜厚（米）= 5.00240E-05/4.5 = 1.11164E-05 m
 *                         ④ 膜厚（微米）= 1.11164E-05 x 1.0E6 = 11.1164 μm
 *                         量纲核对：m³ 除以 m² 得 m，乘 1E6 得 μm，无混用
 * 错误码表 (Codes)      : 8031 信息级 有效沥青含量越出常规带（3 %~7 %）
 *                         8032 信息级 膜厚越出经验带（6 μm~15 μm）
 *                         8033 故障级 入参非有限（NaN/±Inf）
 *                         8034 故障级 组态域越界（比表面积/密度非正、沥青含量越界）
 *                         8035 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧两个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R4 两处除法分别由比表面积与沥青密度域闸、以及 100-Pb 判零保证；
 *                         R23 头注 4 组数字已脚本复算（含 1E6 量纲换算）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 4/10
 *============================================================================*)
FUNCTION FC_DL_AsphaltBinderFilmCalc : BOOL
VAR_INPUT
    fSurfaceAreaM2kg : REAL := 4.5;    // 集料比表面积 [m²/kg] / Aggregate surface area [m² per kg]
    fBinderEffPct    : REAL := 4.9;    // 有效沥青含量 [%]（占混合料总质量） / Effective binder content [percent]
    fBinderSg        : REAL := 1030.0; // 沥青密度 [kg/m³] / Binder density [kg per m³]

VAR_OUTPUT
    fFilmThkUm   : REAL;   // 沥青膜厚度 [μm] / Binder film thickness [μm]
    fBinderVolM3 : REAL;   // 每千克集料上的沥青体积 [m³/kg] / Binder volume per kg of aggregate [m³ per kg]
    bValid       : BOOL;   // 结果可用 [-] / Result valid
    bFault       : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode     : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fAggPct    : REAL := 0.0;   // 集料质量分数 [%] / Aggregate mass fraction [percent]
    _fMassRatio : REAL := 0.0;   // 每千克集料沥青质量 [kg/kg] / Binder mass per kg of aggregate
    _fVolTmp    : REAL := 0.0;   // 沥青体积意图量 [m³/kg] / Binder volume intent [m³ per kg]
    _fFilmTmp   : REAL := 0.0;   // 膜厚意图量 [μm] / Film thickness intent [μm]
    _fFilmM     : REAL := 0.0;   // 膜厚（米）[m] / Film thickness in metres [m]
    _nCode      : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc      : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_ABF_PCT       : REAL := 100.0;   // 百分数换算 [-]
    DL_ABF_UM        : REAL := 1.0E6;   // 米到微米换算 [μm/m] / Micrometres per metre
    DL_ABF_PB_LO     : REAL := 3.0;     // 有效沥青含量下限 [%] / Binder content lower bound
    DL_ABF_PB_HI     : REAL := 7.0;     // 有效沥青含量上限 [%] / Binder content upper bound
    DL_ABF_SA_LO     : REAL := 0.5;     // 比表面积下限 [m²/kg] / Surface area lower bound
    DL_ABF_SA_HI     : REAL := 20.0;    // 比表面积上限 [m²/kg] / Surface area upper bound
    DL_ABF_SG_LO     : REAL := 800.0;   // 沥青密度下限 [kg/m³] / Binder density lower bound
    DL_ABF_SG_HI     : REAL := 1200.0;  // 沥青密度上限 [kg/m³] / Binder density upper bound
    DL_ABF_FILM_LO   : REAL := 6.0;     // 膜厚经验带下限 [μm] / Film band lower bound
    DL_ABF_FILM_HI   : REAL := 15.0;    // 膜厚经验带上限 [μm] / Film band upper bound
    DL_ABF_EPS       : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置：两个模拟出口取安全值 -----------------------------------*)
fFilmThkUm   := 0.0;                                // 膜厚安全值 [μm] / Safe film thickness
fBinderVolM3 := 0.0;                                // 沥青体积安全值 [m³/kg] / Safe binder volume
bValid       := FALSE;                              // 可用标志预置无效 / Validity preset FALSE
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 内部码暂存清零 / Internal code staging cleared
_bCalc       := FALSE;                              // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fSurfaceAreaM2kg <> fSurfaceAreaM2kg) OR (fBinderEffPct <> fBinderEffPct)
            OR (fBinderSg <> fBinderSg)))
         AND (NOT (((fSurfaceAreaM2kg - fSurfaceAreaM2kg) <> (fSurfaceAreaM2kg - fSurfaceAreaM2kg))
                OR ((fBinderEffPct - fBinderEffPct) <> (fBinderEffPct - fBinderEffPct))
                OR ((fBinderSg - fBinderSg) <> (fBinderSg - fBinderSg))));

(*--- 段 3｜组态域闸：三个入参落可信带，且集料质量分数不得退化 -----------------*)
_bDom := (fSurfaceAreaM2kg >= DL_ABF_SA_LO) AND (fSurfaceAreaM2kg <= DL_ABF_SA_HI)
         AND (fBinderEffPct >= DL_ABF_PB_LO) AND (fBinderEffPct <= DL_ABF_PB_HI)
         AND (fBinderSg >= DL_ABF_SG_LO) AND (fBinderSg <= DL_ABF_SG_HI);

(*--- 段 4｜意图量计算：质量比 → 体积 → 膜厚（不写出口，R22） ----------------*)
IF _bFin AND _bDom THEN
    _fAggPct := DL_ABF_PCT - fBinderEffPct;         // 集料质量分数 [%] / Aggregate mass fraction
    IF _fAggPct > DL_ABF_EPS THEN
        _fMassRatio := fBinderEffPct / _fAggPct;    // 每千克集料沥青质量 [kg/kg]，除子已判零
        _fVolTmp    := _fMassRatio / fBinderSg;     // 沥青体积 [m³/kg]，密度已过域闸
        _fFilmM     := _fVolTmp / fSurfaceAreaM2kg; // 膜厚 [m]，比表面积已过域闸
        _fFilmTmp   := _fFilmM * DL_ABF_UM;         // 膜厚 [μm]，1 m = 1E6 μm
        IF (_fFilmTmp < DL_ABF_FILM_LO) OR (_fFilmTmp > DL_ABF_FILM_HI) THEN
            _nCode := 8032;                         // 信息级：膜厚越出经验带 / Info: film out of the empirical band
        END_IF
        _bCalc := TRUE;                             // 计算放行 / Computation released
    END_IF
    IF (fBinderEffPct <= DL_ABF_PB_LO) OR (fBinderEffPct >= DL_ABF_PB_HI) THEN
        _nCode := 8031;                             // 信息级：沥青含量在带边界 / Info: binder content at the band edge
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fAggPct <> _fAggPct) OR (_fMassRatio <> _fMassRatio)
             OR (_fVolTmp <> _fVolTmp) OR (_fFilmM <> _fFilmM) OR (_fFilmTmp <> _fFilmTmp)))
            AND (NOT (((_fAggPct - _fAggPct) <> (_fAggPct - _fAggPct))
                   OR ((_fMassRatio - _fMassRatio) <> (_fMassRatio - _fMassRatio))
                   OR ((_fVolTmp - _fVolTmp) <> (_fVolTmp - _fVolTmp))
                   OR ((_fFilmM - _fFilmM) <> (_fFilmM - _fFilmM))
                   OR ((_fFilmTmp - _fFilmTmp) <> (_fFilmTmp - _fFilmTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧两个模拟出口改写安全值） --------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 8033;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 8034;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid       := FALSE;
    fFilmThkUm   := 0.0;                            // 膜厚改写安全值 / Film thickness rewritten to safe value
    fBinderVolM3 := 0.0;                            // 沥青体积改写安全值 / Binder volume rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 8035;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid       := FALSE;
    fFilmThkUm   := 0.0;
    fBinderVolM3 := 0.0;
ELSE
    fFilmThkUm   := _fFilmTmp;                      // 膜厚唯一写点 [μm] / Single write of the film thickness
    fBinderVolM3 := _fVolTmp;                       // 沥青体积唯一写点 [m³/kg] / Single write of the binder volume
    bValid       := _bCalc;
    nErrCode     := _nCode;
END_IF
FC_DL_AsphaltBinderFilmCalc := bValid;              // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
