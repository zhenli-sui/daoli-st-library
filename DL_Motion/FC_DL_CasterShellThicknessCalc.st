(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CasterShellThicknessCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 凝固坯壳厚度平方根定律与冶金长度。坯壳厚 = 凝固系数 x sqrt(停留
 *                         时间)，冶金长度 = 拉速 x 全凝固时间，另按过热度修正凝固系数。
 *                         工艺背景：坯壳厚度决定拉速上限与二冷强度，冶金长度决定弧形段半径
 *                         与切割点位置。两者一个用 mm 一个用 m，且时间基准一个是 s 一个是
 *                         min，是本域最容易出量纲事故的一对，故本件把双量纲换算写死。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；铸坯半厚与基准过热度由常量承担
 * 单位 (Units)          : 凝固系数 [mm/min^0.5] ｜ 停留时间 [s] 与 [min] 双写
 *                         拉速 [m/min] ｜ 过热度 [℃] ｜ 坯壳厚度 [mm]
 *                         冶金长度 [m] ｜ 凝固分数 [-] ｜ 铸坯半厚 [mm] ｜ 全凝固时间 [min]
 * 手算算例 (Example)    : 凝固系数 24 mm/min^0.5，停留 60 s，拉速 1.2 m/min，过热度 25 ℃
 *                         ① 时间基准换算 = 60/60 = 1.0 min
 *                         ② 过热度修正 = 1 - 0.002x(25-25) = 1.0 → 有效系数 24 mm/min^0.5
 *                         ③ 坯壳厚度 = 24 x sqrt(1.0) = 24.0 mm
 *                         ④ 铸坯半厚 100 mm → 凝固分数 = 24.0/100 = 0.240
 *                         ⑤ 全凝固时间 = (100/24)^2 = 17.361111 min
 *                         ⑥ 冶金长度 = 1.2 x 17.361111 = 20.833333 m
 *                         量纲自洽核对：24 mm x sqrt(min) 与 mm/min^0.5 同量纲；
 *                         冶金长度用 m/min x min = m，未混用 s 基准。
 * 错误码表 (Codes)      : 7771 信息值 坯壳尚未形成（停留时间为零）
 *                         7772 信息级 过热度越界已钳位
 *                         7773 故障级 入参非有限（NaN/±Inf）
 *                         7774 故障级 组态域越界（凝固系数/拉速非正）
 *                         7775 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧
 *                         三个模拟出口全部改写安全值；R22 意图量先算后统一过闸再单点
 *                         写出口；R23 头注 6 组数字已脚本复算，且量纲手算核对已写明；
 *                         R4 两处除法分别由组态域闸与 SQRT 入参非负保证。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 8/10
 *============================================================================*)
FUNCTION FC_DL_CasterShellThicknessCalc : BOOL
VAR_INPUT
    fSolidConst   : REAL := 24.0;     // 凝固系数 [mm/min^0.5] / Solidification coefficient [mm per sqrt(min)]
    fDwellS       : REAL := 60.0;     // 在结晶器内停留时间 [s] / Dwell time inside the mould [s]
    fCastSpeedMpm : REAL := 1.20;     // 拉速 [m/min] / Casting speed [m per min]
    fSuperheatC   : REAL := 25.0;     // 钢水过热度 [℃] / Steel superheat [degC]
END_VAR
VAR_OUTPUT
    fShellThkMm : REAL;   // 坯壳厚度 [mm] / Shell thickness [mm]
    fMetLengthM : REAL;   // 冶金长度 [m] / Metallurgical length [m]
    fSolidFrac  : REAL;   // 凝固分数 [-]，0..1 / Solidified fraction, 0..1
    bValid      : BOOL;   // 结果可用 [-] / Result valid
    bFault      : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode    : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fKeff     : REAL := 0.0;   // 过热度修正后的凝固系数 [mm/min^0.5] / Superheat-corrected coefficient
    _fDwellMin : REAL := 0.0;   // 停留时间换算 [min] / Dwell time in [min]
    _fSuper    : REAL := 0.0;   // 生效过热度 [℃] / Effective superheat [degC]
    _fShellTmp : REAL := 0.0;   // 坯壳厚度意图量 [mm] / Shell thickness intent [mm]
    _fFracTmp  : REAL := 0.0;   // 凝固分数意图量 [-] / Solidified fraction intent
    _fFullMin  : REAL := 0.0;   // 全凝固时间 [min] / Full solidification time [min]
    _fMetTmp   : REAL := 0.0;   // 冶金长度意图量 [m] / Metallurgical length intent [m]
    _nCode     : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin      : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc     : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_STC_HALF_MM   : REAL := 100.0;   // 铸坯半厚（200 mm 厚坯）[mm] / Half section thickness of a 200 mm slab [mm]
    DL_STC_S2MIN     : REAL := 60.0;    // 秒到分换算 [s/min] / Seconds per minute
    DL_STC_SUP_REF   : REAL := 25.0;    // 基准过热度 [℃] / Reference superheat [degC]
    DL_STC_SUP_K     : REAL := 0.002;   // 过热度敏感系数 [1/℃] / Superheat sensitivity [per degC]
    DL_STC_SUP_LO    : REAL := -20.0;   // 过热度钳位下限 [℃] / Superheat clamp lower bound
    DL_STC_SUP_HI    : REAL := 60.0;    // 过热度钳位上限 [℃] / Superheat clamp upper bound
    DL_STC_K_MIN     : REAL := 10.0;    // 凝固系数下限 [mm/min^0.5] / Coefficient lower bound
    DL_STC_K_MAX     : REAL := 40.0;    // 凝固系数上限 [mm/min^0.5] / Coefficient upper bound
    DL_STC_EPS       : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
    DL_STC_ONE       : REAL := 1.0;     // 单位常量 [-] / Unity constant
END_VAR

(*--- 段 1｜出口预置：三个模拟出口取安全值（无坯壳即安全侧） ------------------*)
fShellThkMm := 0.0;                                 // 坯壳厚度安全值 [mm] / Safe shell thickness
fMetLengthM := 0.0;                                 // 冶金长度安全值 [m] / Safe metallurgical length
fSolidFrac  := 0.0;                                 // 凝固分数安全值 [-] / Safe solidified fraction
bValid      := FALSE;                               // 可用标志预置无效 / Validity preset FALSE
bFault      := FALSE;                               // 故障标志预置 / Fault flag preset
nErrCode    := 0;                                   // 码值预置正常 / Code preset normal
_nCode      := 0;                                   // 内部码暂存清零 / Internal code staging cleared
_bCalc      := FALSE;                               // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fSolidConst <> fSolidConst) OR (fDwellS <> fDwellS)
            OR (fCastSpeedMpm <> fCastSpeedMpm) OR (fSuperheatC <> fSuperheatC)))
         AND (NOT (((fSolidConst - fSolidConst) <> (fSolidConst - fSolidConst))
                OR ((fDwellS - fDwellS) <> (fDwellS - fDwellS))
                OR ((fCastSpeedMpm - fCastSpeedMpm) <> (fCastSpeedMpm - fCastSpeedMpm))
                OR ((fSuperheatC - fSuperheatC) <> (fSuperheatC - fSuperheatC))));

(*--- 段 3｜组态域闸：凝固系数落可信带、拉速为正、停留时间非负 -----------------*)
_bDom := (fSolidConst >= DL_STC_K_MIN) AND (fSolidConst <= DL_STC_K_MAX)
         AND (fCastSpeedMpm > DL_STC_EPS) AND (fDwellS >= 0.0);

(*--- 段 4｜意图量计算：有效系数 → 坯壳 → 分数 → 全凝固时间 → 冶金长度 --------*)
IF _bFin AND _bDom THEN
    _fSuper := fSuperheatC;                         // 过热度取原值 / Superheat as-is
    IF _fSuper > DL_STC_SUP_HI THEN
        _fSuper := DL_STC_SUP_HI;                   // 上限钳位 / Clamped to the upper bound
        _nCode := 7772;                             // 信息级：过热度越界 / Info: superheat clamped
    ELSIF _fSuper < DL_STC_SUP_LO THEN
        _fSuper := DL_STC_SUP_LO;                   // 下限钳位 / Clamped to the lower bound
        _nCode := 7772;                             // 信息级：过热度越界 / Info: superheat clamped
    END_IF
    _fKeff := fSolidConst * (DL_STC_ONE - DL_STC_SUP_K * (_fSuper - DL_STC_SUP_REF));  // 有效系数
    _fDwellMin := fDwellS / DL_STC_S2MIN;           // 停留时间换算 [min]，除子为常量
    _fShellTmp := _fKeff * SQRT(_fDwellMin);        // 坯壳厚度 [mm]，入参非负已闸
    _fFracTmp  := _fShellTmp / DL_STC_HALF_MM;      // 凝固分数 [-]，除子为常量非零
    IF _fFracTmp > DL_STC_ONE THEN
        _fFracTmp := DL_STC_ONE;                    // 分数上限钳位（全凝固封顶） / Fraction capped at unity
    END_IF
    IF _fShellTmp < DL_STC_EPS THEN
        _nCode := 7771;                             // 信息级：坯壳尚未形成 / Info: shell not yet formed
    END_IF
    _fFullMin := (DL_STC_HALF_MM / _fKeff) * (DL_STC_HALF_MM / _fKeff);  // 全凝固时间 [min]，除子已过域闸
    _fMetTmp  := fCastSpeedMpm * _fFullMin;         // 冶金长度 [m]，m/min x min = m
    _bCalc    := TRUE;                              // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fKeff <> _fKeff) OR (_fDwellMin <> _fDwellMin) OR (_fShellTmp <> _fShellTmp)
             OR (_fFracTmp <> _fFracTmp) OR (_fFullMin <> _fFullMin) OR (_fMetTmp <> _fMetTmp)))
            AND (NOT (((_fKeff - _fKeff) <> (_fKeff - _fKeff))
                   OR ((_fDwellMin - _fDwellMin) <> (_fDwellMin - _fDwellMin))
                   OR ((_fShellTmp - _fShellTmp) <> (_fShellTmp - _fShellTmp))
                   OR ((_fFracTmp - _fFracTmp) <> (_fFracTmp - _fFracTmp))
                   OR ((_fFullMin - _fFullMin) <> (_fFullMin - _fFullMin))
                   OR ((_fMetTmp - _fMetTmp) <> (_fMetTmp - _fMetTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧三个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault      := TRUE;                            // 入参或组态不可用 / Inputs or configuration unusable
    IF NOT _bFin THEN
        nErrCode := 7773;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7774;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid      := FALSE;
    fShellThkMm := 0.0;                             // 坯壳厚度改写安全值 / Shell thickness rewritten to safe value
    fMetLengthM := 0.0;                             // 冶金长度改写安全值 / Metallurgical length rewritten to safe value
    fSolidFrac  := 0.0;                             // 凝固分数改写安全值 / Solidified fraction rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault      := TRUE;                            // 出口污染判故障 / Polluted outlet treated as fault
    nErrCode    := 7775;                            // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid      := FALSE;
    fShellThkMm := 0.0;
    fMetLengthM := 0.0;
    fSolidFrac  := 0.0;
ELSE
    fShellThkMm := _fShellTmp;                      // 坯壳厚度唯一写点 [mm] / Single write of shell thickness
    fMetLengthM := _fMetTmp;                        // 冶金长度唯一写点 [m] / Single write of metallurgical length
    fSolidFrac  := _fFracTmp;                       // 凝固分数唯一写点 [-] / Single write of solidified fraction
    bValid      := _bCalc;
    nErrCode    := _nCode;                          // 信息码出口 / Information code outlet
END_IF
FC_DL_CasterShellThicknessCalc := bValid;           // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
