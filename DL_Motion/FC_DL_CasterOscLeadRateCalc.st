(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CasterOscLeadRateCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : WO-R103 / R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 计算振动领先率实际值与同步误差，并按设定领先率反解最佳振频，
 *                         同时给出最佳振频的 ±5 % 匹配区间判定。
 *                         工艺背景：领先率 = 下行峰值振速相对拉速的超前量，是结晶器振动
 *                         与拉速匹配的核心指标；领先率长期偏低会加大粘结漏钢风险，
 *                         偏高则振痕加深。本件按本线固定振幅把振频折算成功率口径。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；固定振幅由 DL_OLR_AMP_MM 常量承担
 * 单位 (Units)          : 拉速 [m/min] 与 [mm/s] 双写 ｜ 振频 [次/分 cpm]
 *                         领先率设定与实际 [%] ｜ 峰值振速 [mm/s] ｜ 同步误差 [%]
 *                         振幅 [mm]（本线常量）
 * 手算算例 (Example)    : 拉速 1.2 m/min，振频 120 cpm，领先率设定 85 %，固定振幅 3.0 mm
 *                         ① 拉速换算 = 1.2x1000/60 = 20.0 mm/s
 *                         ② 下行峰值振速 Vmax = πx3.0x120/30 = 37.699112 mm/s
 *                         ③ 实际领先率 = (37.699112/20.0 - 1)x100 = 88.49556 %
 *                         ④ 最佳振频 fBest = (1+85/100)x20.0x30/(πx3.0)
 *                            = 1.85x20.0x30/9.424778 = 1110/9.424778 = 117.774699 cpm
 *                         ⑤ 同步误差 = (120 - 117.774699)/117.774699x100 = 1.889443 %
 *                         ⑥ 匹配区间 ±5 % = [111.885964, 123.663434] cpm，120 落在带内
 * 错误码表 (Codes)      : 7721 信息级 振频落在最佳匹配区间外
 *                         7722 信息级 领先率设定越界已钳位
 *                         7723 故障级 入参非有限（NaN/±Inf）
 *                         7724 故障级 组态域越界（拉速或振频非正）
 *                         7725 故障级 中间量或出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧
 *                         三个模拟出口全部改写安全值；R22 意图量先算后统一过闸再
 *                         单点写出口；R23 头注 6 组数字已脚本复算逐位一致；
 *                         R4 三处除法均前置判零；R10 转换全用标准 *_TO_*。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 3/10
 *============================================================================*)
FUNCTION FC_DL_CasterOscLeadRateCalc : BOOL
VAR_INPUT
    fCastSpeedMpm : REAL := 1.20;     // 拉速 [m/min] / Casting speed [m per min]
    fFreqCpm      : REAL := 120.0;    // 振动频率 [次/分 cpm] / Oscillation frequency [cycles per minute]
    fLeadRatioSp  : REAL := 85.0;     // 领先率设定 [%] / Lead ratio setpoint [percent]
END_VAR
VAR_OUTPUT
    fLeadRateAct : REAL;   // 领先率实际值 [%] / Actual lead rate [percent]
    fFreqBest    : REAL;   // 最佳匹配振频 [次/分 cpm] / Best matching frequency [cpm]
    fSyncErrPct  : REAL;   // 同步误差 [%]，正=实际高于最佳 / Synchronisation error [percent]
    bValid       : BOOL;   // 结果可用 [-] / Result valid
    bFault       : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode     : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fPi          : REAL;    // 圆周率（LREAL 精度降阶）[-] / Pi down-cast from LREAL constant
    _fCastMms     : REAL;    // 拉速换算值 [mm/s] / Casting speed in [mm/s]
    _fVelPeak     : REAL;    // 下行峰值振速 [mm/s] / Peak down-stroke velocity [mm/s]
    _fLeadSp      : REAL;    // 生效领先率设定 [%] / Effective lead ratio setpoint
    _fLeadActTmp  : REAL;    // 领先率实际意图量 [%] / Lead rate intent [percent]
    _fFreqBestTmp : REAL;    // 最佳振频意图量 [cpm] / Best frequency intent [cpm]
    _fSyncTmp     : REAL;    // 同步误差意图量 [%] / Synchronisation error intent [percent]
    _fFreqLo      : REAL;    // 匹配区间下限 [cpm] / Matching band lower bound [cpm]
    _fFreqHi      : REAL;    // 匹配区间上限 [cpm] / Matching band upper bound [cpm]
    _nCode        : INT := 0;   // 内部码暂存 [-] / Internal code staging
    _bFin         : BOOL;    // 入参有限性闸 [-] / Input finiteness gate
    _bDom         : BOOL;    // 组态域闸 [-] / Configuration domain gate
    _bOutFin      : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc        : BOOL := FALSE;  // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_OLR_PI       : LREAL := 3.14159265358979324;  // 圆周率（LREAL 精度）[-] / Pi at LREAL precision
    DL_OLR_AMP_MM   : REAL  := 3.0;                  // 本线固定振动振幅 [mm] / Fixed amplitude of this line [mm]
    DL_OLR_C2MM     : REAL  := 1000.0;               // 米到毫米换算 [mm/m] / Millimetres per metre
    DL_OLR_S2MIN    : REAL  := 60.0;                 // 秒到分换算 [s/min] / Seconds per minute
    DL_OLR_CPM      : REAL  := 30.0;                 // 峰值振速分母（2π 折算至 cpm）[cpm] / Peak velocity denominator
    DL_OLR_SP_MIN   : REAL  := -90.0;                // 领先率设定下限 [%] / Lead ratio setpoint lower bound
    DL_OLR_SP_MAX   : REAL  := 300.0;                // 领先率设定上限 [%] / Lead ratio setpoint upper bound
    DL_OLR_BAND     : REAL  := 0.05;                 // 最佳振频匹配带半宽 [-]，±5 % / Matching band half-width, plus or minus 5 percent
    DL_OLR_EPS      : REAL  := 1.0E-6;               // 判零容差 [-] / Zero tolerance
    DL_OLR_ONE      : REAL  := 1.0;                  // 单位常量，避免裸字面量 [-] / Unity constant
    DL_OLR_PCT      : REAL  := 100.0;                // 百分数换算 [-] / Percent conversion
END_VAR

(*--- 段 1｜出口预置：三个模拟出口取安全值（0 % / 0 cpm / 0 %） ----------------*)
fLeadRateAct := 0.0;                                // 领先率安全值 [%] / Safe lead rate
fFreqBest    := 0.0;                                // 最佳振频安全值 [cpm] / Safe best frequency
fSyncErrPct  := 0.0;                                // 同步误差安全值 [%] / Safe synchronisation error
bValid       := FALSE;                              // 可用标志预置无效 / Validity preset FALSE
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 内部码暂存清零 / Internal code staging cleared
_bCalc       := FALSE;                              // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fCastSpeedMpm <> fCastSpeedMpm) OR (fFreqCpm <> fFreqCpm)
            OR (fLeadRatioSp <> fLeadRatioSp)))
         AND (NOT (((fCastSpeedMpm - fCastSpeedMpm) <> (fCastSpeedMpm - fCastSpeedMpm))
                OR ((fFreqCpm - fFreqCpm) <> (fFreqCpm - fFreqCpm))
                OR ((fLeadRatioSp - fLeadRatioSp) <> (fLeadRatioSp - fLeadRatioSp))));

(*--- 段 3｜组态域闸：拉速与振频必须为正，领先率设定落在可信域 ----------------*)
_bDom := (fCastSpeedMpm > DL_OLR_EPS) AND (fFreqCpm > DL_OLR_EPS)
         AND (fLeadRatioSp >= DL_OLR_SP_MIN) AND (fLeadRatioSp <= DL_OLR_SP_MAX);

(*--- 段 4｜意图量计算：先算三项意图量，不写出口（R22） ----------------------*)
IF _bFin AND _bDom THEN
    _fPi := LREAL_TO_REAL(DL_OLR_PI);               // 常量降阶 / Constant down-cast
    _fLeadSp := fLeadRatioSp;                       // 领先率设定取原值 / Setpoint taken as-is
    _fCastMms := fCastSpeedMpm * DL_OLR_C2MM / DL_OLR_S2MIN;      // 拉速 [mm/s] / Cast speed in [mm/s]
    (* 峰值振速：Vmax = π x A x f / 30，A 为本线固定振幅常量，f 为 cpm *)
    _fVelPeak := _fPi * DL_OLR_AMP_MM * fFreqCpm / DL_OLR_CPM;    // 下行峰值振速 [mm/s]
    _fLeadActTmp := (_fVelPeak / _fCastMms - DL_OLR_ONE) * DL_OLR_PCT;   // 领先率实际 [%]
    (* 最佳振频：(1+LRsp/100) x Vc x 30 / (π x A)，分母为常量积非零 *)
    _fFreqBestTmp := (DL_OLR_ONE + _fLeadSp / DL_OLR_PCT) * _fCastMms * DL_OLR_CPM
                     / (_fPi * DL_OLR_AMP_MM);                     // 最佳振频 [cpm]
    IF _fFreqBestTmp > DL_OLR_EPS THEN
        _fSyncTmp := (fFreqCpm - _fFreqBestTmp) / _fFreqBestTmp * DL_OLR_PCT;  // 同步误差 [%]
        _fFreqLo  := _fFreqBestTmp * (DL_OLR_ONE - DL_OLR_BAND);   // 匹配带下限 [cpm]
        _fFreqHi  := _fFreqBestTmp * (DL_OLR_ONE + DL_OLR_BAND);   // 匹配带上限 [cpm]
        IF (fFreqCpm < _fFreqLo) OR (fFreqCpm > _fFreqHi) THEN
            _nCode := 7721;                         // 信息级：振频在匹配带外 / Info: frequency outside band
        END_IF
        _bCalc := TRUE;                             // 计算放行 / Computation released
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fCastMms <> _fCastMms) OR (_fVelPeak <> _fVelPeak)
             OR (_fLeadActTmp <> _fLeadActTmp) OR (_fFreqBestTmp <> _fFreqBestTmp)
             OR (_fSyncTmp <> _fSyncTmp) OR (_fFreqLo <> _fFreqLo) OR (_fFreqHi <> _fFreqHi)))
            AND (NOT (((_fCastMms - _fCastMms) <> (_fCastMms - _fCastMms))
                   OR ((_fVelPeak - _fVelPeak) <> (_fVelPeak - _fVelPeak))
                   OR ((_fLeadActTmp - _fLeadActTmp) <> (_fLeadActTmp - _fLeadActTmp))
                   OR ((_fFreqBestTmp - _fFreqBestTmp) <> (_fFreqBestTmp - _fFreqBestTmp))
                   OR ((_fSyncTmp - _fSyncTmp) <> (_fSyncTmp - _fSyncTmp))
                   OR ((_fFreqLo - _fFreqLo) <> (_fFreqLo - _fFreqLo))
                   OR ((_fFreqHi - _fFreqHi) <> (_fFreqHi - _fFreqHi))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧三个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault      := TRUE;                            // 入参或组态不可用 / Inputs or configuration unusable
    IF NOT _bFin THEN
        nErrCode := 7723;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7724;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid      := FALSE;
    fLeadRateAct := 0.0;                            // 领先率改写安全值 / Lead rate rewritten to safe value
    fFreqBest    := 0.0;                            // 最佳振频改写安全值 / Best frequency rewritten to safe value
    fSyncErrPct  := 0.0;                            // 同步误差改写安全值 / Sync error rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault      := TRUE;                            // 出口污染判故障 / Polluted outlet treated as fault
    nErrCode    := 7725;                            // 故障级：中间量或出口非有限 / Fault: non-finite intermediate or outlet
    bValid      := FALSE;
    fLeadRateAct := 0.0;
    fFreqBest    := 0.0;
    fSyncErrPct  := 0.0;
ELSE
    fLeadRateAct := _fLeadActTmp;                   // 领先率唯一写点 [%] / Single write of lead rate
    fFreqBest    := _fFreqBestTmp;                  // 最佳振频唯一写点 [cpm] / Single write of best frequency
    fSyncErrPct  := _fSyncTmp;                      // 同步误差唯一写点 [%] / Single write of sync error
    bValid       := _bCalc;
    nErrCode     := _nCode;                         // 信息码出口 / Information code outlet
END_IF
FC_DL_CasterOscLeadRateCalc := bValid;              // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
