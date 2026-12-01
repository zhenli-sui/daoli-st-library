(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltVoidParamCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 沥青混合料体积指标三算：空隙率 VV、矿料间隙率 VMA、沥青饱和度
 *                         VFA。由毛体积相对密度、理论最大相对密度、油石比与矿料毛体积
 *                         相对密度一次算出三个互相约束的指标。
 *                         工艺背景：VV/VMA/VFA 三者不是独立的，VV 与 VMA 定了 VFA 就定了。
 *                         现场最常见的错误是只调油石比把 VV 压到目标，却把 VMA 压到规范
 *                         下限以下（矿料间隙不够，沥青被"挤"出来泛油）。故本件一次给全
 *                         三个量并在头注写明彼此约束，避免单指标调参。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 毛体积相对密度 [-]（g/cm³ 无量纲）｜ 理论最大相对密度 [-]
 *                         油石比 [%]（沥青质量占矿料质量比）｜ 矿料毛体积相对密度 [-]
 *                         空隙率 [%] ｜ 矿料间隙率 [%] ｜ 沥青饱和度 [%]
 * 手算算例 (Example)    : 毛体积密度 2.400，理论最大密度 2.500，油石比 5.0 %，
 *                         矿料毛体积密度 2.700
 *                         ① 空隙率 VV = (1 - 2.400/2.500) x 100 = (1-0.960000)x100 = 4.000 %
 *                         ② 矿料质量分数 = 100 - 5.0 = 95.0 %
 *                         ③ 矿料占体积 = 2.400 x 95.0/2.700 = 228.000/2.700 = 84.444444 %
 *                         ④ 矿料间隙率 VMA = 100 - 84.444444 = 15.555556 %
 *                         ⑤ 沥青饱和度 VFA = (15.555556-4.000000)/15.555556 x 100
 *                            = 11.555556/15.555556 x 100 = 74.285714 %
 *                         约束核对：VMA - VV = 11.555556 = 有效沥青体积分数，量纲自洽
 * 错误码表 (Codes)      : 8021 信息级 空隙率越出常规带（3 %~8 %）
 *                         8022 信息级 矿料间隙率低于规范下限（14 %）
 *                         8023 故障级 入参非有限（NaN/±Inf）
 *                         8024 故障级 组态域越界（密度非正、油石比越界、毛体积超理论最大）
 *                         8025 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧三个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R4 三处除法分别由理论最大密度、矿料密度、VMA 的域闸前置保证；
 *                         R23 头注 5 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 3/10
 *============================================================================*)
FUNCTION FC_DL_AsphaltVoidParamCalc : BOOL
VAR_INPUT
    fBulkSg      : REAL := 2.400;   // 试件毛体积相对密度 [-] / Bulk specific gravity of the specimen
    fTheoMaxSg   : REAL := 2.500;   // 理论最大相对密度 [-] / Theoretical maximum specific gravity
    fBinderPct   : REAL := 5.0;     // 油石比 [%] / Binder content by mass of aggregate [percent]
    fAggBulkSg   : REAL := 2.700;   // 矿料毛体积相对密度 [-] / Bulk specific gravity of the aggregate
END_VAR
VAR_OUTPUT
    fVv     : REAL;   // 空隙率 VV [%] / Air void content [percent]
    fVma    : REAL;   // 矿料间隙率 VMA [%] / Voids in the mineral aggregate [percent]
    fVfa    : REAL;   // 沥青饱和度 VFA [%] / Voids filled with asphalt [percent]
    bValid  : BOOL;   // 结果可用 [-] / Result valid
    bFault  : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode: INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fAggPct    : REAL := 0.0;   // 矿料质量分数 [%] / Aggregate mass fraction [percent]
    _fAggVolPct : REAL := 0.0;   // 矿料占体积分数 [%] / Aggregate volume fraction [percent]
    _fVvTmp     : REAL := 0.0;   // 空隙率意图量 [%] / Air void intent [percent]
    _fVmaTmp    : REAL := 0.0;   // 间隙率意图量 [%] / VMA intent [percent]
    _fVfaTmp    : REAL := 0.0;   // 饱和度意图量 [%] / VFA intent [percent]
    _nCode      : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc      : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_AVP_PCT      : REAL := 100.0;  // 百分数换算 [-] / Percent conversion
    DL_AVP_SG_MIN   : REAL := 1.000;  // 相对密度下限 [-] / Specific gravity lower bound
    DL_AVP_SG_MAX   : REAL := 3.500;  // 相对密度上限 [-] / Specific gravity upper bound
    DL_AVP_PB_LO    : REAL := 2.0;    // 油石比下限 [%] / Binder content lower bound
    DL_AVP_PB_HI    : REAL := 10.0;   // 油石比上限 [%] / Binder content upper bound
    DL_AVP_VV_LO    : REAL := 3.0;    // 空隙率常规带下限 [%] / Air void band lower bound
    DL_AVP_VV_HI    : REAL := 8.0;    // 空隙率常规带上限 [%] / Air void band upper bound
    DL_AVP_VMA_MIN  : REAL := 14.0;   // 矿料间隙率规范下限 [%] / VMA specification floor
    DL_AVP_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置：三个模拟出口取安全值 -----------------------------------*)
fVv      := 0.0;                                    // 空隙率安全值 [%] / Safe air void content
fVma     := 0.0;                                    // 间隙率安全值 [%] / Safe VMA
fVfa     := 0.0;                                    // 饱和度安全值 [%] / Safe VFA
bValid   := FALSE;                                  // 可用标志预置无效 / Validity preset FALSE
bFault   := FALSE;                                  // 故障标志预置 / Fault flag preset
nErrCode := 0;                                      // 码值预置正常 / Code preset normal
_nCode   := 0;                                      // 内部码暂存清零 / Internal code staging cleared
_bCalc   := FALSE;                                  // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fBulkSg <> fBulkSg) OR (fTheoMaxSg <> fTheoMaxSg)
            OR (fBinderPct <> fBinderPct) OR (fAggBulkSg <> fAggBulkSg)))
         AND (NOT (((fBulkSg - fBulkSg) <> (fBulkSg - fBulkSg))
                OR ((fTheoMaxSg - fTheoMaxSg) <> (fTheoMaxSg - fTheoMaxSg))
                OR ((fBinderPct - fBinderPct) <> (fBinderPct - fBinderPct))
                OR ((fAggBulkSg - fAggBulkSg) <> (fAggBulkSg - fAggBulkSg))));

(*--- 段 3｜组态域闸：三个密度落域、油石比落域、毛体积不得超理论最大 ----------*)
_bDom := (fBulkSg >= DL_AVP_SG_MIN) AND (fBulkSg <= DL_AVP_SG_MAX)
         AND (fTheoMaxSg >= DL_AVP_SG_MIN) AND (fTheoMaxSg <= DL_AVP_SG_MAX)
         AND (fAggBulkSg >= DL_AVP_SG_MIN) AND (fAggBulkSg <= DL_AVP_SG_MAX)
         AND (fBinderPct >= DL_AVP_PB_LO) AND (fBinderPct <= DL_AVP_PB_HI)
         AND (fBulkSg <= fTheoMaxSg);

(*--- 段 4｜意图量计算：VV → VMA → VFA（不写出口，R22） ---------------------*)
IF _bFin AND _bDom THEN
    _fVvTmp := (1.0 - fBulkSg / fTheoMaxSg) * DL_AVP_PCT;      // 空隙率 [%]
    _fAggPct := DL_AVP_PCT - fBinderPct;                       // 矿料质量分数 [%]
    _fAggVolPct := fBulkSg * _fAggPct / fAggBulkSg;            // 矿料占体积分数 [%]
    _fVmaTmp := DL_AVP_PCT - _fAggVolPct;                      // 矿料间隙率 [%]
    IF _fVmaTmp > DL_AVP_EPS THEN
        _fVfaTmp := (_fVmaTmp - _fVvTmp) / _fVmaTmp * DL_AVP_PCT;   // 沥青饱和度 [%]，除子已判零
    ELSE
        _fVfaTmp := 0.0;                                       // 退化分母：饱和度取零（安全侧）
    END_IF
    IF (_fVvTmp < DL_AVP_VV_LO) OR (_fVvTmp > DL_AVP_VV_HI) THEN
        _nCode := 8021;                             // 信息级：空隙率越出常规带 / Info: air void out of the usual band
    END_IF
    IF _fVmaTmp < DL_AVP_VMA_MIN THEN
        _nCode := 8022;                             // 信息级：间隙率低于规范下限 / Info: VMA below the specification floor
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fAggPct <> _fAggPct) OR (_fAggVolPct <> _fAggVolPct)
             OR (_fVvTmp <> _fVvTmp) OR (_fVmaTmp <> _fVmaTmp) OR (_fVfaTmp <> _fVfaTmp)))
            AND (NOT (((_fAggPct - _fAggPct) <> (_fAggPct - _fAggPct))
                   OR ((_fAggVolPct - _fAggVolPct) <> (_fAggVolPct - _fAggVolPct))
                   OR ((_fVvTmp - _fVvTmp) <> (_fVvTmp - _fVvTmp))
                   OR ((_fVmaTmp - _fVmaTmp) <> (_fVmaTmp - _fVmaTmp))
                   OR ((_fVfaTmp - _fVfaTmp) <> (_fVfaTmp - _fVfaTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧三个模拟出口改写安全值） --------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 8023;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 8024;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid := FALSE;
    fVv    := 0.0;                                  // 空隙率改写安全值 / Air void rewritten to safe value
    fVma   := 0.0;                                  // 间隙率改写安全值 / VMA rewritten to safe value
    fVfa   := 0.0;                                  // 饱和度改写安全值 / VFA rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 8025;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid := FALSE;
    fVv    := 0.0;
    fVma   := 0.0;
    fVfa   := 0.0;
ELSE
    fVv    := _fVvTmp;                              // 空隙率唯一写点 [%] / Single write of the air void content
    fVma   := _fVmaTmp;                             // 间隙率唯一写点 [%] / Single write of the VMA
    fVfa   := _fVfaTmp;                             // 饱和度唯一写点 [%] / Single write of the VFA
    bValid := _bCalc;
    nErrCode := _nCode;
END_IF
FC_DL_AsphaltVoidParamCalc := bValid;               // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
