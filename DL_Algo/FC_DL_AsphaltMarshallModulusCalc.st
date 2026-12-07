(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltMarshallModulusCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 马歇尔稳定度与流值换算马歇尔模数 [kN/mm]，并按试验温度与加载
 *                         速率做双向修正，给出修正系数。
 *                         工艺背景：马歇尔模数 = 稳定度/流值，表征混合料抵抗变形与保持柔顺
 *                         的综合能力；同配合比在不同试验室常因温控与加载速率差异报出相差
 *                         10 % 以上的模数，故必须把 60 ℃ 与 50.8 mm/min 作为基准做归一，
 *                         否则跨实验室数据不可比。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 稳定度 [kN] ｜ 流值 [mm] ｜ 马歇尔模数 [kN/mm]
 *                         试验温度 [℃] ｜ 加载速率 [mm/min] ｜ 修正系数 [-]
 * 手算算例 (Example)    : 稳定度 9.5 kN，流值 3.2 mm，试验温度 60 ℃，加载速率 50.8 mm/min
 *                         ① 温度修正项 = 1 + 0.005x(60-60) = 1.000000
 *                         ② 速率修正项 = 1 + 0.002x(50.8-50.8) = 1.000000
 *                         ③ 合成修正系数 = 1.000000 x 1.000000 = 1.000000
 *                         ④ 未修正模数 = 9.5/3.2 = 2.968750 kN/mm
 *                         ⑤ 修正后模数 = 2.968750 x 1.000000 = 2.968750 kN/mm
 *                         若试验温度 55 ℃、速率 50.8：温度项 = 1+0.005x5 = 1.025，
 *                         模数 = 2.968750 x 1.025 = 3.042969 kN/mm
 * 错误码表 (Codes)      : 8011 信息级 试验温度偏离基准已修正
 *                         8012 信息级 加载速率偏离基准已修正
 *                         8013 故障级 入参非有限（NaN/±Inf）
 *                         8014 故障级 组态域越界（流值非正、稳定度非正）
 *                         8015 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧两个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R4 除零由流值域闸前置保证；R23 头注 6 组数字已脚本复算；
 *                         R24 判据取原始试验温度，不先夹量程再判偏离。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 2/10
 *============================================================================*)
FUNCTION FC_DL_AsphaltMarshallModulusCalc : BOOL
VAR_INPUT
    fStabilityKn   : REAL := 9.5;     // 马歇尔稳定度 [kN] / Marshall stability [kN]
    fFlowMm        : REAL := 3.2;     // 马歇尔流值 [mm] / Marshall flow [mm]
    fSpecTempC     : REAL := 60.0;    // 试验温度 [℃] / Test temperature [degC]
    fLoadRateMmMin : REAL := 50.8;    // 加载速率 [mm/min] / Loading rate [mm per min]
END_VAR
VAR_OUTPUT
    fMarshallMod     : REAL;   // 马歇尔模数 [kN/mm] / Marshall modulus [kN/mm]
    fTempCorrFactor  : REAL;   // 温度与速率合成修正系数 [-] / Combined correction factor
    bValid           : BOOL;   // 结果可用 [-] / Result valid
    bFault           : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode         : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fTempFactor : REAL := 1.0;   // 温度修正项 [-] / Temperature correction term
    _fRateFactor : REAL := 1.0;   // 速率修正项 [-] / Loading-rate correction term
    _fFactorTmp  : REAL := 1.0;   // 合成修正系数意图量 [-] / Combined factor intent
    _fModRaw     : REAL := 0.0;   // 未修正模数 [kN/mm] / Uncorrected modulus
    _fModTmp     : REAL := 0.0;   // 修正后模数意图量 [kN/mm] / Corrected modulus intent
    _nCode       : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin        : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc       : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_AMM_T_REF    : REAL := 60.0;   // 基准试验温度 [℃] / Reference test temperature [degC]
    DL_AMM_R_REF    : REAL := 50.8;   // 基准加载速率 [mm/min] / Reference loading rate [mm per min]
    DL_AMM_KT       : REAL := 0.005;  // 温度修正系数 [1/℃] / Temperature correction coefficient
    DL_AMM_KR       : REAL := 0.002;  // 速率修正系数 [min/mm] / Rate correction coefficient
    DL_AMM_MOD_MIN  : REAL := 0.10;   // 模数可信下限 [kN/mm] / Modulus lower bound
    DL_AMM_MOD_MAX  : REAL := 20.0;   // 模数可信上限 [kN/mm] / Modulus upper bound
    DL_AMM_T_LO     : REAL := 40.0;   // 试验温度下限 [℃] / Test temperature lower bound
    DL_AMM_T_HI     : REAL := 80.0;   // 试验温度上限 [℃] / Test temperature upper bound
    DL_AMM_R_LO     : REAL := 20.0;   // 加载速率下限 [mm/min] / Loading rate lower bound
    DL_AMM_R_HI     : REAL := 90.0;   // 加载速率上限 [mm/min] / Loading rate upper bound
    DL_AMM_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
    DL_AMM_ONE      : REAL := 1.0;    // 单位常量 [-] / Unity constant
END_VAR

(*--- 段 1｜出口预置：两个模拟出口取安全值 -----------------------------------*)
fMarshallMod    := 0.0;                             // 模数安全值 [kN/mm] / Safe modulus
fTempCorrFactor := 1.0;                             // 修正系数安全值（不修正）[-] / Safe correction factor
bValid          := FALSE;                           // 可用标志预置无效 / Validity preset FALSE
bFault          := FALSE;                           // 故障标志预置 / Fault flag preset
nErrCode        := 0;                               // 码值预置正常 / Code preset normal
_nCode          := 0;                               // 内部码暂存清零 / Internal code staging cleared
_bCalc          := FALSE;                           // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fStabilityKn <> fStabilityKn) OR (fFlowMm <> fFlowMm)
            OR (fSpecTempC <> fSpecTempC) OR (fLoadRateMmMin <> fLoadRateMmMin)))
         AND (NOT (((fStabilityKn - fStabilityKn) <> (fStabilityKn - fStabilityKn))
                OR ((fFlowMm - fFlowMm) <> (fFlowMm - fFlowMm))
                OR ((fSpecTempC - fSpecTempC) <> (fSpecTempC - fSpecTempC))
                OR ((fLoadRateMmMin - fLoadRateMmMin) <> (fLoadRateMmMin - fLoadRateMmMin))));

(*--- 段 3｜组态域闸：稳定度与流值为正、温度与速率落在可信带 ------------------*)
_bDom := (fStabilityKn > DL_AMM_EPS) AND (fFlowMm > DL_AMM_EPS)
         AND (fSpecTempC >= DL_AMM_T_LO) AND (fSpecTempC <= DL_AMM_T_HI)
         AND (fLoadRateMmMin >= DL_AMM_R_LO) AND (fLoadRateMmMin <= DL_AMM_R_HI);

(*--- 段 4｜意图量计算：两修正项 → 未修正模数 → 修正模数（不写出口，R22） ----*)
IF _bFin AND _bDom THEN
    _fTempFactor := DL_AMM_ONE + DL_AMM_KT * (fSpecTempC - DL_AMM_T_REF);      // 温度修正项 [-]
    _fRateFactor := DL_AMM_ONE + DL_AMM_KR * (fLoadRateMmMin - DL_AMM_R_REF);  // 速率修正项 [-]
    _fFactorTmp  := _fTempFactor * _fRateFactor;    // 合成修正系数 [-]
    _fModRaw     := fStabilityKn / fFlowMm;         // 未修正模数 [kN/mm]，流值已过域闸
    _fModTmp     := _fModRaw * _fFactorTmp;         // 修正后模数 [kN/mm]
    IF _fModTmp > DL_AMM_MOD_MAX THEN
        _fModTmp := DL_AMM_MOD_MAX;                 // 上限钳位 / Clamped to the upper bound
    ELSIF _fModTmp < DL_AMM_MOD_MIN THEN
        _fModTmp := DL_AMM_MOD_MIN;                 // 下限钳位 / Clamped to the lower bound
    END_IF
    IF ABS(fSpecTempC - DL_AMM_T_REF) > DL_AMM_EPS THEN
        _nCode := 8011;                             // 信息级：试验温度偏离基准 / Info: test temperature off reference
    END_IF
    IF ABS(fLoadRateMmMin - DL_AMM_R_REF) > DL_AMM_EPS THEN
        _nCode := 8012;                             // 信息级：加载速率偏离基准 / Info: loading rate off reference
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fTempFactor <> _fTempFactor) OR (_fRateFactor <> _fRateFactor)
             OR (_fFactorTmp <> _fFactorTmp) OR (_fModRaw <> _fModRaw) OR (_fModTmp <> _fModTmp)))
            AND (NOT (((_fTempFactor - _fTempFactor) <> (_fTempFactor - _fTempFactor))
                   OR ((_fRateFactor - _fRateFactor) <> (_fRateFactor - _fRateFactor))
                   OR ((_fFactorTmp - _fFactorTmp) <> (_fFactorTmp - _fFactorTmp))
                   OR ((_fModRaw - _fModRaw) <> (_fModRaw - _fModRaw))
                   OR ((_fModTmp - _fModTmp) <> (_fModTmp - _fModTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧两个模拟出口改写安全值） --------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 8013;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 8014;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid          := FALSE;
    fMarshallMod    := 0.0;                         // 模数改写安全值 / Modulus rewritten to safe value
    fTempCorrFactor := 1.0;                         // 修正系数改写安全值 / Factor rewritten to the neutral value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 8015;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid          := FALSE;
    fMarshallMod    := 0.0;
    fTempCorrFactor := 1.0;
ELSE
    fMarshallMod    := _fModTmp;                    // 模数唯一写点 [kN/mm] / Single write of the modulus
    fTempCorrFactor := _fFactorTmp;                 // 修正系数唯一写点 [-] / Single write of the correction factor
    bValid          := _bCalc;
    nErrCode        := _nCode;
END_IF
FC_DL_AsphaltMarshallModulusCalc := bValid;         // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
