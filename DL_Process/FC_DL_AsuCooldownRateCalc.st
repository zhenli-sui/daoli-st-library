(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsuCooldownRateCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 冷箱冷却降温速率与积液（开车降温）时间估算。三个出口：
 *                         ① 降温速率（K/h）——净制冷量除以冷箱热容；
 *                         ② 预计降温时长（h）——总温差除以降温速率；
 *                         ③ 总需冷量（kJ）——冷箱热容乘总温差。
 *                         净制冷量 = 膨胀机制冷量 - 冷损，冷损必须扣，否则会把开车时间
 *                         算短 30 % 以上。冷箱热容按等效比热 0.5 kJ/(kg·K) 计（钢构件、
 *                         管道、珠光砂与铝带填料的加权等效值），由用户给出冷箱总质量。
 *                         工艺背景：空分开车最耗时的就是冷箱降温，一般要求控制在 4 K/h
 *                         以内以保护铝制板翅式换热器不被温差应力撕裂。本件的输出直接
 *                         用于制定降温曲线与判断是否要加开膨胀机。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 质量 [kg] ｜ 温度 [℃] ｜ 功率 [kW] ｜ 能量 [kJ] ｜ 降温速率 [K/h]
 *                         时长 [h] ｜ 等效比热 [kJ/(kg·K)] ｜ 小时转秒 [s/h]
 * 手算算例 (Example)    : 冷箱等效质量 200000 kg，起始 35.0 ℃，目标 -185.0 ℃，
 *                         膨胀机制冷 200.0 kW，冷损 75.0 kW，等效比热 0.5 kJ/(kg·K)
 *                         ① 冷箱热容 = 200000 x 0.5 = 100000.0 kJ/K
 *                         ② 总温差 = 35.0 - (-185.0) = 220.0 K
 *                         ③ 总需冷量 = 100000.0 x 220.0 = 22000000.0 kJ
 *                         ④ 净制冷量 = 200.0 - 75.0 = 125.0 kW
 *                         ⑤ 降温速率 = 125.0 x 3600 / 100000.0 = 4.500000 K/h
 *                         ⑥ 预计降温时长 = 220.0 / 4.500000 = 48.888889 h ≈ 49 h
 *                         ⑦ 若冷损升到 120.0 kW：净制冷 80.0 kW → 速率 2.880000 K/h，
 *                            时长 76.388889 h，开车时间几乎翻倍
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算（含净制冷量 <= 0）即置
 *                         bValid = FALSE，并把三个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 5 个浮点入参 ∪ 6 个本拍中间量 ∪ 3 个出口量，
 *                         不可信时三个出口全部改写 0.0；R22 意图量先全部算完再统一裁决，
 *                         出口只在末尾单点写；R4 除零保护——两个分母（冷箱热容、降温速率）
 *                         均先过 > EPS 闸，且净制冷量 <= 0 时直接判不可算，不产生负时长；
 *                         R23 头注 7 组数字已脚本复算，逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 8/10
 *============================================================================*)
FUNCTION FC_DL_AsuCooldownRateCalc : BOOL
VAR_INPUT
    fMassT        : REAL := 200000.0;  // 冷箱等效质量 [kg] / Equivalent cold-box mass [kg]
    fTempStartC   : REAL := 35.0;      // 起始温度 [℃] / Start temperature [degC]
    fTempTargetC  : REAL := -185.0;    // 目标温度 [℃] / Target temperature [degC]
    fRefrigKw     : REAL := 200.0;     // 膨胀机制冷量 [kW] / Expander refrigeration [kW]
    fLossKw       : REAL := 75.0;      // 冷损 [kW] / Cold loss [kW]
END_VAR
VAR_OUTPUT
    fRateKh        : REAL;   // 降温速率 [K/h] / Cooling rate [K/h]
    fCooldownH     : REAL;   // 预计降温时长 [h] / Estimated cooldown duration [h]
    fTotalRefrigKj : REAL;   // 总需冷量 [kJ] / Total refrigeration required [kJ]
    bValid         : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fCapTmp    : REAL := 0.0;   // 冷箱热容意图 [kJ/K] / Cold-box heat capacity intent [kJ/K]
    _fDeltaTmp  : REAL := 0.0;   // 总温差意图 [K] / Total temperature difference intent [K]
    _fTotalTmp  : REAL := 0.0;   // 总需冷量意图 [kJ] / Total refrigeration intent [kJ]
    _fNetTmp    : REAL := 0.0;   // 净制冷量意图 [kW] / Net refrigeration intent [kW]
    _fRateTmp   : REAL := 0.0;   // 降温速率意图 [K/h] / Cooling rate intent [K/h]
    _fHourTmp   : REAL := 0.0;   // 降温时长意图 [h] / Cooldown duration intent [h]
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bPos       : BOOL := FALSE; // 净制冷为正闸 [-] / Positive net refrigeration gate
END_VAR
VAR CONSTANT
    DL_ACR_CP      : REAL := 0.5;      // 冷箱等效比热 [kJ/(kg·K)] / Equivalent specific heat [kJ/(kg K)]
    DL_ACR_SEC     : REAL := 3600.0;   // 小时转秒 [s/h] / Seconds per hour
    DL_ACR_MASS_MIN: REAL := 100.0;    // 冷箱质量下限 [kg] / Cold-box mass floor [kg]
    DL_ACR_MASS_MAX: REAL := 1.0E7;    // 冷箱质量上限 [kg] / Cold-box mass ceiling [kg]
    DL_ACR_RATE_MAX: REAL := 20.0;     // 降温速率上限 [K/h]（超此值判测点异常） / Cooling rate ceiling
    DL_ACR_TMAX    : REAL := 200.0;    // 温度量程上限 [℃] / Temperature ceiling [degC]
    DL_ACR_TMIN    : REAL := -273.0;   // 温度量程下限 [℃] / Temperature floor [degC]
    DL_ACR_EPS     : REAL := 1.0E-6;   // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信时长不得进开车计划，R19） ------------------*)
fRateKh        := 0.0;                              // 速率安全值 [K/h] / Safe cooling rate
fCooldownH     := 0.0;                              // 时长安全值 [h] / Safe duration
fTotalRefrigKj := 0.0;                              // 总冷量安全值 [kJ] / Safe total refrigeration
bValid         := FALSE;                            // 可信标志预置 FALSE
_fCapTmp   := 0.0;                                  // 意图量安全初值 / Safe intent initialisation
_fDeltaTmp := 0.0;
_fTotalTmp := 0.0;
_fNetTmp   := 0.0;
_fRateTmp  := 0.0;
_fHourTmp  := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fMassT <> fMassT) OR (fTempStartC <> fTempStartC) OR (fTempTargetC <> fTempTargetC)
            OR (fRefrigKw <> fRefrigKw) OR (fLossKw <> fLossKw)))
         AND (NOT (((fMassT - fMassT) <> (fMassT - fMassT))
                OR ((fTempStartC - fTempStartC) <> (fTempStartC - fTempStartC))
                OR ((fTempTargetC - fTempTargetC) <> (fTempTargetC - fTempTargetC))
                OR ((fRefrigKw - fRefrigKw) <> (fRefrigKw - fRefrigKw))
                OR ((fLossKw - fLossKw) <> (fLossKw - fLossKw))));

(*--- 段 3｜组态域闸：质量/温度在量程内、目标必低于起始、冷损非负 --------------*)
_bDom := (fMassT >= DL_ACR_MASS_MIN) AND (fMassT <= DL_ACR_MASS_MAX)
         AND (fTempStartC <= DL_ACR_TMAX) AND (fTempTargetC >= DL_ACR_TMIN)
         AND (fTempStartC > fTempTargetC)           // 降温必有正温差
         AND (fRefrigKw >= 0.0) AND (fLossKw >= 0.0)
         AND (fRefrigKw <= 1.0E5) AND (fLossKw <= 1.0E5);

(*--- 段 4｜意图量计算：热容 → 温差 → 总冷量 → 净制冷 → 速率 → 时长（不写出口）*)
IF _bFin AND _bDom THEN
    _fCapTmp   := fMassT * DL_ACR_CP;                            // 冷箱热容 [kJ/K]
    _fDeltaTmp := fTempStartC - fTempTargetC;                    // 总温差 [K]
    _fTotalTmp := _fCapTmp * _fDeltaTmp;                         // 总需冷量 [kJ]
    _fNetTmp   := fRefrigKw - fLossKw;                           // 净制冷量 [kW]
    _bPos      := (_fNetTmp > DL_ACR_EPS);
    IF (_fCapTmp > DL_ACR_EPS) AND _bPos THEN
        _fRateTmp := _fNetTmp * DL_ACR_SEC / _fCapTmp;           // 降温速率 [K/h]（两个分母均已闸）
    ELSE
        _fRateTmp := 0.0;
    END_IF
    IF _fRateTmp > DL_ACR_EPS THEN
        _fHourTmp := _fDeltaTmp / _fRateTmp;                     // 降温时长 [h]（分母已闸）
    ELSE
        _fHourTmp := 0.0;                                        // 无净制冷即无法估算时长
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fCapTmp <> _fCapTmp) OR (_fDeltaTmp <> _fDeltaTmp) OR (_fTotalTmp <> _fTotalTmp)
             OR (_fNetTmp <> _fNetTmp) OR (_fRateTmp <> _fRateTmp) OR (_fHourTmp <> _fHourTmp)))
            AND (NOT (((_fCapTmp - _fCapTmp) <> (_fCapTmp - _fCapTmp))
                   OR ((_fDeltaTmp - _fDeltaTmp) <> (_fDeltaTmp - _fDeltaTmp))
                   OR ((_fTotalTmp - _fTotalTmp) <> (_fTotalTmp - _fTotalTmp))
                   OR ((_fNetTmp - _fNetTmp) <> (_fNetTmp - _fNetTmp))
                   OR ((_fRateTmp - _fRateTmp) <> (_fRateTmp - _fRateTmp))
                   OR ((_fHourTmp - _fHourTmp) <> (_fHourTmp - _fHourTmp))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin AND _bPos AND (_fRateTmp <= DL_ACR_RATE_MAX) THEN
    fRateKh        := _fRateTmp;                    // 速率唯一写点 [K/h] / Single rate write
    fCooldownH     := _fHourTmp;                    // 时长唯一写点 [h] / Single duration write
    fTotalRefrigKj := _fTotalTmp;                   // 总冷量唯一写点 [kJ] / Single total write
    bValid         := TRUE;                         // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fRateKh        := 0.0;                          // 不可信：维持安全值 / Untrusted: keep the safe value
    fCooldownH     := 0.0;
    fTotalRefrigKj := 0.0;
    bValid         := FALSE;
END_IF
FC_DL_AsuCooldownRateCalc := bValid;                 // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
