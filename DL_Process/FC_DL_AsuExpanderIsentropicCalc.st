(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsuExpanderIsentropicCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 透平膨胀机等熵效率与制冷量核算。由进出口压力温度四个测点算出：
 *                         ① 等熵效率 = 等熵焓降 / 实际焓降；
 *                         ② 单位制冷量 = 实际焓降（kJ/kg）；
 *                         ③ 制冷功率 = 单位制冷量 x 质量流量（kW）。
 *                         等熵出口温度按理想气体等熵关系 T_out,s = T_in x (p_out/p_in)^((k-1)/k)
 *                         求得，其中空气取 k = 1.4、cp = 1.005 kJ/(kg·K)。标态流量按
 *                         1.293 kg/Nm³ 折算质量流量。
 *                         工艺背景：膨胀机是整个空分装置唯一的制冷源，等熵效率每降 1 个点，
 *                         冷量就少 1 %，直接反映到冷箱降温时间与液氧产量上。现场没有在线
 *                         焓差计，只能靠这四个测点反算，故本件是能效考核的核心件。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 压力 [bar(a)] ｜ 温度 [K] ｜ 流量 [Nm³/h] ｜ 焓 [kJ/kg] ｜ 功率 [kW]
 *                         等熵效率 [%] ｜ 绝热指数 [-] ｜ 定压比热 [kJ/(kg·K)] ｜ 标态密度 [kg/Nm³]
 * 手算算例 (Example)    : 进口 5.0 bar(a) / 300.0 K，出口 1.3 bar(a) / 170.0 K，流量 20000 Nm³/h
 *                         ① 压比 = 1.3 / 5.0 = 0.2600
 *                         ② 指数 = (1.4 - 1) / 1.4 = 0.285714
 *                         ③ 温度比 = 0.2600^0.285714 = 0.680534
 *                         ④ 等熵出口温度 = 300.0 x 0.680534 = 204.1601 K
 *                         ⑤ 等熵焓降 = 1.005 x (300.0 - 204.1601) = 96.3191 kJ/kg
 *                         ⑥ 实际焓降 = 1.005 x (300.0 - 170.0) = 130.6500 kJ/kg
 *                         ⑦ 等熵效率 = 96.3191 / 130.6500 x 100 = 73.7230 %
 *                         ⑧ 质量流量 = 20000 x 1.293 / 3600 = 7.183333 kg/s
 *                         ⑨ 制冷功率 = 130.6500 x 7.183333 = 938.5025 kW
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算即置 bValid = FALSE，并把
 *                         三个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 5 个浮点入参 ∪ 9 个本拍中间量 ∪ 3 个出口量，
 *                         不可信时三个出口全部改写 0.0；R22 意图量先全部算完再统一裁决，
 *                         出口只在末尾单点写；R4 除零保护——三个分母（进口压力、实际焓降、
 *                         压比）均先过 ABS(...) > EPS 或 > 0 闸；R23 头注 9 组数字已脚本
 *                         复算，逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 3/10
 *============================================================================*)
FUNCTION FC_DL_AsuExpanderIsentropicCalc : BOOL
VAR_INPUT
    fPInBara  : REAL := 5.0;      // 进口压力 [bar(a)] / Inlet pressure [bar abs]
    fTInK     : REAL := 300.0;    // 进口温度 [K] / Inlet temperature [K]
    fPOutBara : REAL := 1.3;      // 出口压力 [bar(a)] / Outlet pressure [bar abs]
    fTOutK    : REAL := 170.0;    // 出口温度 [K] / Outlet temperature [K]
    fFlowNm3h : REAL := 20000.0;  // 标态流量 [Nm³/h] / Normal volumetric flow [Nm3/h]
END_VAR
VAR_OUTPUT
    fIsenEff    : REAL;   // 等熵效率 [%] / Isentropic efficiency [percent]
    fRefrigKjKg : REAL;   // 单位制冷量 [kJ/kg] / Specific refrigeration [kJ/kg]
    fRefrigKw   : REAL;   // 制冷功率 [kW] / Refrigeration power [kW]
    bValid      : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fRatioTmp  : REAL := 0.0;   // 压比意图 [-] / Pressure ratio intent
    _fExpTmp    : REAL := 0.0;   // 等熵指数 [-] / Isentropic exponent
    _fTisTmp    : REAL := 0.0;   // 等熵出口温度意图 [K] / Isentropic outlet temperature intent [K]
    _fHisTmp    : REAL := 0.0;   // 等熵焓降意图 [kJ/kg] / Isentropic enthalpy drop intent [kJ/kg]
    _fHactTmp   : REAL := 0.0;   // 实际焓降意图 [kJ/kg] / Actual enthalpy drop intent [kJ/kg]
    _fEffTmp    : REAL := 0.0;   // 等熵效率意图 [%] / Isentropic efficiency intent [percent]
    _fMassTmp   : REAL := 0.0;   // 质量流量意图 [kg/s] / Mass flow intent [kg/s]
    _fKwTmp     : REAL := 0.0;   // 制冷功率意图 [kW] / Refrigeration power intent [kW]
    _fTmpDiff   : REAL := 0.0;   // 进出口温差 [K] / Inlet-to-outlet temperature difference [K]
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bPhys      : BOOL := FALSE; // 物理合理性闸 [-] / Physical plausibility gate
END_VAR
VAR CONSTANT
    DL_AEI_K      : REAL := 1.4;      // 空气绝热指数 [-] / Air isentropic exponent
    DL_AEI_CP     : REAL := 1.005;    // 空气定压比热 [kJ/(kg·K)] / Air specific heat at constant pressure
    DL_AEI_RHON   : REAL := 1.293;    // 标态空气密度 [kg/Nm³] / Normal air density [kg/Nm3]
    DL_AEI_SEC    : REAL := 3600.0;   // 小时转秒 [s/h] / Seconds per hour
    DL_AEI_EFFMAX : REAL := 100.0;    // 等熵效率物理上限 [%] / Physical efficiency ceiling [percent]
    DL_AEI_EFFMIN : REAL := 1.0;      // 等熵效率物理下限 [%] / Physical efficiency floor [percent]
    DL_AEI_PMAX   : REAL := 100.0;    // 压力上限 [bar(a)] / Pressure ceiling [bar abs]
    DL_AEI_TMAX   : REAL := 1000.0;   // 温度上限 [K] / Temperature ceiling [K]
    DL_AEI_EPS    : REAL := 1.0E-6;   // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信能效不得进考核报表，R19） ------------------*)
fIsenEff    := 0.0;                                 // 等熵效率安全值 [%] / Safe isentropic efficiency
fRefrigKjKg := 0.0;                                // 单位制冷量安全值 [kJ/kg] / Safe specific refrigeration
fRefrigKw   := 0.0;                                 // 制冷功率安全值 [kW] / Safe refrigeration power
bValid      := FALSE;                               // 可信标志预置 FALSE
_fEffTmp  := 0.0;                                   // 意图量安全初值 / Safe intent initialisation
_fHisTmp  := 0.0;
_fHactTmp := 0.0;
_fKwTmp   := 0.0;
_fMassTmp := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fPInBara <> fPInBara) OR (fTInK <> fTInK) OR (fPOutBara <> fPOutBara)
            OR (fTOutK <> fTOutK) OR (fFlowNm3h <> fFlowNm3h)))
         AND (NOT (((fPInBara - fPInBara) <> (fPInBara - fPInBara))
                OR ((fTInK - fTInK) <> (fTInK - fTInK))
                OR ((fPOutBara - fPOutBara) <> (fPOutBara - fPOutBara))
                OR ((fTOutK - fTOutK) <> (fTOutK - fTOutK))
                OR ((fFlowNm3h - fFlowNm3h) <> (fFlowNm3h - fFlowNm3h))));

(*--- 段 3｜组态域闸：膨胀必为降压降温、压力温度流量在物理区间 ----------------*)
_bDom := (fPInBara > DL_AEI_EPS) AND (fPInBara <= DL_AEI_PMAX)
         AND (fPOutBara > DL_AEI_EPS) AND (fPOutBara <= DL_AEI_PMAX)
         AND (fPOutBara < fPInBara)                 // 膨胀机必为降压
         AND (fTInK > DL_AEI_EPS) AND (fTInK <= DL_AEI_TMAX)
         AND (fTOutK > DL_AEI_EPS) AND (fTOutK <= DL_AEI_TMAX)
         AND (fTOutK < fTInK)                       // 膨胀必为降温
         AND (fFlowNm3h >= 0.0) AND (fFlowNm3h <= 1.0E7);

(*--- 段 4｜意图量计算：压比 → 等熵温度 → 两个焓降 → 效率 → 功率（不写出口）--*)
IF _bFin AND _bDom THEN
    _fRatioTmp := fPOutBara / fPInBara;                          // 压比 [-]
    _fExpTmp   := (DL_AEI_K - 1.0) / DL_AEI_K;                   // 等熵指数 [-]
    _fTisTmp   := fTInK * EXPT(_fRatioTmp, _fExpTmp);            // 等熵出口温度 [K]
    _fTmpDiff  := fTInK - fTOutK;                                // 实际温降 [K]
    _fHisTmp   := DL_AEI_CP * (fTInK - _fTisTmp);                // 等熵焓降 [kJ/kg]
    _fHactTmp  := DL_AEI_CP * _fTmpDiff;                         // 实际焓降 [kJ/kg]
    IF _fHactTmp > DL_AEI_EPS THEN
        _fEffTmp := _fHisTmp / _fHactTmp * 100.0;                // 等熵效率 [%]（分母已闸）
    ELSE
        _fEffTmp := 0.0;                                         // 无温降即无效率可言
    END_IF
    _fMassTmp := fFlowNm3h * DL_AEI_RHON / DL_AEI_SEC;           // 质量流量 [kg/s]
    _fKwTmp   := _fHactTmp * _fMassTmp;                          // 制冷功率 [kW]
END_IF

(*--- 段 5｜物理合理性闸：效率必须落在 (0, 100]，否则测点必错 -----------------*)
_bPhys := _bFin AND _bDom AND (_fEffTmp > DL_AEI_EFFMIN) AND (_fEffTmp <= DL_AEI_EFFMAX);

(*--- 段 6｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fRatioTmp <> _fRatioTmp) OR (_fExpTmp <> _fExpTmp) OR (_fTisTmp <> _fTisTmp)
             OR (_fHisTmp <> _fHisTmp) OR (_fHactTmp <> _fHactTmp) OR (_fEffTmp <> _fEffTmp)
             OR (_fMassTmp <> _fMassTmp) OR (_fKwTmp <> _fKwTmp) OR (_fTmpDiff <> _fTmpDiff)))
            AND (NOT (((_fRatioTmp - _fRatioTmp) <> (_fRatioTmp - _fRatioTmp))
                   OR ((_fExpTmp - _fExpTmp) <> (_fExpTmp - _fExpTmp))
                   OR ((_fTisTmp - _fTisTmp) <> (_fTisTmp - _fTisTmp))
                   OR ((_fHisTmp - _fHisTmp) <> (_fHisTmp - _fHisTmp))
                   OR ((_fHactTmp - _fHactTmp) <> (_fHactTmp - _fHactTmp))
                   OR ((_fEffTmp - _fEffTmp) <> (_fEffTmp - _fEffTmp))
                   OR ((_fMassTmp - _fMassTmp) <> (_fMassTmp - _fMassTmp))
                   OR ((_fKwTmp - _fKwTmp) <> (_fKwTmp - _fKwTmp))
                   OR ((_fTmpDiff - _fTmpDiff) <> (_fTmpDiff - _fTmpDiff))));

(*--- 段 7｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bPhys AND _bOutFin THEN
    fIsenEff    := _fEffTmp;                        // 等熵效率唯一写点 [%] / Single efficiency write
    fRefrigKjKg := _fHactTmp;                       // 单位制冷量唯一写点 [kJ/kg] / Single specific write
    fRefrigKw   := _fKwTmp;                         // 制冷功率唯一写点 [kW] / Single power write
    bValid      := TRUE;                            // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fIsenEff    := 0.0;                             // 不可信：维持安全值 / Untrusted: keep the safe value
    fRefrigKjKg := 0.0;
    fRefrigKw   := 0.0;
    bValid      := FALSE;
END_IF
FC_DL_AsuExpanderIsentropicCalc := bValid;           // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
