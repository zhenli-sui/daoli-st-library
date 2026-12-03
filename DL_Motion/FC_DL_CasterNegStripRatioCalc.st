(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CasterNegStripRatioCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 由非正弦波形参数与拉速反算负滑脱时间 tN、负滑脱率与振痕深度。
 *                         下行段内模振速度绝对值大于拉速的区间即负滑脱区，用反余弦解
 *                         出该区间的半宽相角，再折算成时间。
 *                         工艺背景：负滑脱是坯壳拉裂的"自愈窗口"，tN 过短则漏钢风险上升，
 *                         tN 过长则振痕加深、卷渣概率增大，故必须实时可算、可监视。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 上游 FC_DL_CasterOscWaveformCalc（同一时间扭曲波形模型）
 * 单位 (Units)          : 振幅 [mm] ｜ 振频 [次/分 cpm] ｜ 偏斜率 [-]
 *                         拉速 [m/min] 与 [mm/s] 双写 ｜ 负滑脱时间 [s]
 *                         负滑脱率 [-]（无量纲比值） ｜ 振痕深度 [mm]
 *                         相位角速率 [rad/s] ｜ 反余弦相角 [rad]
 * 手算算例 (Example)    : A=3.0 mm，f=120 cpm，s=0.10，拉速 1.2 m/min
 *                         ① 周期 T = 60/120 = 0.5 s，下行时间占比 rDown = 1-(0.5+0.10) = 0.4
 *                         ② 下行相位速率 Kdn = π/(0.4x0.5) = 15.707963 rad/s
 *                         ③ 下行峰值速度 = 3.0x15.707963 = 47.123890 mm/s
 *                         ④ 拉速 = 1.2x1000/60 = 20.0 mm/s
 *                         ⑤ 速度比 sN = 20.0/47.123890 = 0.424413
 *                         ⑥ 半宽相角 = ACOS(0.424413) = 1.132471 rad
 *                         ⑦ 负滑脱时间 tN = 2x1.132471/15.707963 = 0.144191 s
 *                         ⑧ 负滑脱率 = tN/T = 0.144191/0.5 = 0.288381（28.84 %）
 *                         ⑨ 振痕深度 = 0.15x0.144191x20.0 = 0.432573 mm
 * 错误码表 (Codes)      : 7711 信息级 速度比 >=1，本拍无负滑脱
 *                         7712 信息级 偏斜率越界已钳位
 *                         7713 故障级 入参非有限（NaN/±Inf）
 *                         7714 故障级 组态域越界（振幅/频率非正、下行占比退化）
 *                         7715 故障级 中间量或出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧
 *                         三个模拟出口全部改写安全值（tN=0、率=0、深度=0）；
 *                         R22 意图量先算后统一过闸再单点写出口；R23 头注 9 组数字
 *                         已脚本复算；R4 反余弦定义域由 0 <= sN < 1 判定前置保证。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 2/10
 *============================================================================*)
FUNCTION FC_DL_CasterNegStripRatioCalc : BOOL
VAR_INPUT
    fAmpMm        : REAL := 3.0;      // 振动振幅（半行程）[mm] / Oscillation amplitude, half stroke [mm]
    fFreqCpm      : REAL := 120.0;    // 振动频率 [次/分 cpm] / Oscillation frequency [cycles per minute]
    fSkewRatio    : REAL := 0.10;     // 偏斜率 [-]，正=上行慢下行快 / Skew ratio, positive means slower up-stroke
    fCastSpeedMpm : REAL := 1.20;     // 拉速 [m/min] / Casting speed [m per min]
END_VAR
VAR_OUTPUT
    fNegStripS      : REAL;   // 负滑脱时间 tN [s] / Negative strip time [s]
    fNegStripRatio  : REAL;   // 负滑脱率 tN/T [-]，无量纲 / Negative strip ratio, dimensionless
    fOscMarkDepthMm : REAL;   // 振痕深度经验估算 [mm] / Empirical oscillation mark depth [mm]
    bValid          : BOOL;   // 结果可用 [-] / Result valid
    bFault          : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode        : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fPi         : REAL;   // 圆周率（LREAL 精度降阶）[-] / Pi down-cast from LREAL constant
    _fAmp        : REAL := 0.0;   // 振幅 [mm] / Amplitude [mm]
    _fSkew       : REAL := 0.0;   // 生效偏斜率 [-] / Effective skew ratio
    _fFreqHz     : REAL := 1.0;   // 频率 [Hz] / Frequency [Hz]
    _fPeriodS    : REAL := 1.0;   // 周期 [s] / Period [s]
    _fRUp        : REAL := 0.5;   // 上行时间占比 [-] / Up-stroke time fraction
    _fRDown      : REAL := 0.5;   // 下行时间占比 [-] / Down-stroke time fraction
    _fKDown      : REAL := 0.0;   // 下行相位角速率 [rad/s] / Down-stroke phase rate
    _fVelPeakDn  : REAL := 0.0;   // 下行峰值速度绝对值 [mm/s] / Absolute peak down velocity
    _fCastMms    : REAL := 0.0;   // 拉速换算值 [mm/s] / Casting speed in [mm/s]
    _fSpeedRatio : REAL := 0.0;   // 拉速与下行峰值速度之比 [-] / Ratio of cast speed to peak down velocity
    _fHalfAngle  : REAL := 0.0;   // 负滑脱区半宽相角 [rad] / Half-width phase angle of the negative strip zone
    _fTmp        : REAL := 0.0;   // 速度比钳位用中间量 [-] / Intermediate for ratio clamping
    _fCalcTmp    : REAL := 0.0;   // 负滑脱时间意图量 [s] / Negative strip time intent [s]
    _fRatioTmp   : REAL := 0.0;   // 负滑脱率意图量 [-] / Negative strip ratio intent
    _fDepthTmp   : REAL := 0.0;   // 振痕深度意图量 [mm] / Mark depth intent [mm]
    _nCode       : INT := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin        : BOOL;   // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL;   // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc       : BOOL;   // 计算放行标志 [-] / Computation permission flag
    _bNoStrip    : BOOL;   // 无负滑脱信息标志 [-] / No-negative-strip information flag
END_VAR
VAR CONSTANT
    DL_NSR_PI        : LREAL := 3.14159265358979324;  // 圆周率（LREAL 精度）[-] / Pi at LREAL precision
    DL_NSR_AMP_MIN   : REAL  := 0.1;                  // 振幅下限 [mm] / Amplitude lower bound
    DL_NSR_AMP_MAX   : REAL  := 20.0;                 // 振幅上限 [mm] / Amplitude upper bound
    DL_NSR_SKEW_MAX  : REAL  := 0.45;                 // 偏斜率绝对值上限 [-] / Absolute skew upper bound
    DL_NSR_S2MIN     : REAL  := 60.0;                 // 秒到分换算 [s/min] / Seconds per minute
    DL_NSR_M2MM      : REAL  := 1000.0;               // 米到毫米换算 [mm/m] / Millimetres per metre
    DL_NSR_MARKK     : REAL  := 0.15;                 // 振痕深度经验系数 [mm/(mm/s x s)] / Empirical mark-depth factor
    DL_NSR_MARKMAX   : REAL  := 2.0;                  // 振痕深度硬上限 [mm] / Hard ceiling of mark depth
    DL_NSR_EPS       : REAL  := 1.0E-6;               // 判零容差 [-] / Zero tolerance
    DL_NSR_ONE       : REAL  := 1.0;                  // 单位常量，避免裸字面量 [-] / Unity constant
END_VAR

(*--- 段 1｜出口预置：三个模拟出口全部取安全值（无负滑脱即安全侧） -------------*)
fNegStripS      := 0.0;                             // 负滑脱时间安全值 [s] / Safe negative strip time
fNegStripRatio  := 0.0;                             // 负滑脱率安全值 [-] / Safe negative strip ratio
fOscMarkDepthMm := 0.0;                             // 振痕深度安全值 [mm] / Safe mark depth
bValid          := FALSE;                           // 可用标志预置无效 / Validity preset FALSE
bFault          := FALSE;                           // 故障标志预置 / Fault flag preset
nErrCode        := 0;                               // 码值预置正常 / Code preset normal
_nCode          := 0;                               // 内部码暂存清零 / Internal code staging cleared
_bCalc          := FALSE;                           // 计算默认不放行 / Computation defaults to blocked
_bNoStrip       := FALSE;                           // 无负滑脱标志预清 / No-strip flag pre-cleared

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判，R19 取原值） ------------*)
_bFin := (NOT ((fAmpMm <> fAmpMm) OR (fFreqCpm <> fFreqCpm)
            OR (fSkewRatio <> fSkewRatio) OR (fCastSpeedMpm <> fCastSpeedMpm)))
         AND (NOT (((fAmpMm - fAmpMm) <> (fAmpMm - fAmpMm))
                OR ((fFreqCpm - fFreqCpm) <> (fFreqCpm - fFreqCpm))
                OR ((fSkewRatio - fSkewRatio) <> (fSkewRatio - fSkewRatio))
                OR ((fCastSpeedMpm - fCastSpeedMpm) <> (fCastSpeedMpm - fCastSpeedMpm))));

(*--- 段 3｜组态域闸：振幅频率为正、偏斜率不越域、拉速非负且有限 ---------------*)
_bDom := (fAmpMm >= DL_NSR_AMP_MIN) AND (fAmpMm <= DL_NSR_AMP_MAX)
         AND (fFreqCpm > DL_NSR_EPS) AND (fCastSpeedMpm >= 0.0);

(*--- 段 4｜意图量计算：先算 tN / 率 / 深度，不写出口（R22） ------------------*)
IF _bFin AND _bDom THEN
    _fPi := LREAL_TO_REAL(DL_NSR_PI);               // 常量降阶 / Constant down-cast
    _fAmp := fAmpMm;                                // 振幅取原值 / Amplitude as-is
    _fSkew := fSkewRatio;                           // 偏斜率取原值 / Skew as-is
    IF _fSkew > DL_NSR_SKEW_MAX THEN
        _fSkew := DL_NSR_SKEW_MAX;                  // 上限钳位 / Clamped to upper bound
        _nCode := 7712;                             // 信息级：偏斜率越界 / Info: skew clamped
    ELSIF _fSkew < -DL_NSR_SKEW_MAX THEN
        _fSkew := -DL_NSR_SKEW_MAX;                 // 下限钳位 / Clamped to lower bound
        _nCode := 7712;                             // 信息级：偏斜率越界 / Info: skew clamped
    END_IF
    _fFreqHz  := fFreqCpm / DL_NSR_S2MIN;           // 频率 [Hz]，除子为常量 / Frequency, constant divisor
    _fPeriodS := DL_NSR_ONE / _fFreqHz;             // 周期 [s]，频率已过域闸 / Period, divisor gated
    _fRUp     := 0.5 + _fSkew;                      // 上行时间占比 [-] / Up fraction
    _fRDown   := DL_NSR_ONE - _fRUp;                // 下行时间占比 [-] / Down fraction
    IF _fRDown > DL_NSR_EPS THEN
        _fKDown     := _fPi / (_fRDown * _fPeriodS);    // 下行相位速率 [rad/s]，除子已判零 / Down phase rate
        _fVelPeakDn := _fAmp * _fKDown;                 // 下行峰值速度 [mm/s] / Peak down velocity
        _fCastMms   := fCastSpeedMpm * DL_NSR_M2MM / DL_NSR_S2MIN;  // 拉速 [mm/s] / Cast speed in [mm/s]
        _fSpeedRatio := _fCastMms / _fVelPeakDn;        // 速度比 [-]，峰值速度已判非零 / Speed ratio
        IF _fSpeedRatio >= DL_NSR_ONE THEN
            _bNoStrip   := TRUE;                        // 拉速已超下行峰值：无负滑脱 / No negative strip possible
            _fHalfAngle := 0.0;                         // 半宽相角取零 / Half-width angle set to zero
        ELSE
            _fTmp := _fSpeedRatio;                      // 钳位中间量 / Clamping intermediate
            IF _fTmp < 0.0 THEN
                _fTmp := 0.0;                           // 反余弦定义域下界 / Domain lower bound for ACOS
            END_IF
            IF _fTmp > DL_NSR_ONE THEN
                _fTmp := DL_NSR_ONE;                    // 反余弦定义域上界 / Domain upper bound for ACOS
            END_IF
            _fHalfAngle := ACOS(_fTmp);                 // 半宽相角 [rad] / Half-width phase angle
        END_IF
        _fCalcTmp := 2.0 * _fHalfAngle / _fKDown;       // 负滑脱时间意图量 [s] / Negative strip time intent
        _fRatioTmp := _fCalcTmp / _fPeriodS;            // 负滑脱率意图量 [-] / Negative strip ratio intent
        _fDepthTmp := DL_NSR_MARKK * _fCalcTmp * _fCastMms;  // 振痕深度意图量 [mm] / Mark depth intent
        IF _fDepthTmp > DL_NSR_MARKMAX THEN
            _fDepthTmp := DL_NSR_MARKMAX;               // 深度硬上限钳位 [mm] / Hard depth ceiling
        END_IF
        IF _fDepthTmp < 0.0 THEN
            _fDepthTmp := 0.0;                          // 深度物理下界 / Physical depth floor
        END_IF
        _bCalc := TRUE;                                 // 计算放行 / Computation released
        IF _bNoStrip THEN
            _nCode := 7711;                             // 信息级：无负滑脱 / Info: no negative strip
        END_IF
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） -----------------*)
_bOutFin := (NOT ((_fHalfAngle <> _fHalfAngle) OR (_fKDown <> _fKDown)
             OR (_fPeriodS <> _fPeriodS) OR (_fVelPeakDn <> _fVelPeakDn)
             OR (_fCastMms <> _fCastMms) OR (_fSpeedRatio <> _fSpeedRatio)
             OR (_fCalcTmp <> _fCalcTmp) OR (_fRatioTmp <> _fRatioTmp) OR (_fDepthTmp <> _fDepthTmp)))
            AND (NOT (((_fHalfAngle - _fHalfAngle) <> (_fHalfAngle - _fHalfAngle))
                   OR ((_fKDown - _fKDown) <> (_fKDown - _fKDown))
                   OR ((_fPeriodS - _fPeriodS) <> (_fPeriodS - _fPeriodS))
                   OR ((_fVelPeakDn - _fVelPeakDn) <> (_fVelPeakDn - _fVelPeakDn))
                   OR ((_fCastMms - _fCastMms) <> (_fCastMms - _fCastMms))
                   OR ((_fSpeedRatio - _fSpeedRatio) <> (_fSpeedRatio - _fSpeedRatio))
                   OR ((_fCalcTmp - _fCalcTmp) <> (_fCalcTmp - _fCalcTmp))
                   OR ((_fRatioTmp - _fRatioTmp) <> (_fRatioTmp - _fRatioTmp))
                   OR ((_fDepthTmp - _fDepthTmp) <> (_fDepthTmp - _fDepthTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧三个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault          := TRUE;                        // 入参或组态不可用 / Inputs or configuration unusable
    IF NOT _bFin THEN
        nErrCode := 7713;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7714;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid          := FALSE;
    fNegStripS      := 0.0;                         // 时间改写安全值 / Time rewritten to safe value
    fNegStripRatio  := 0.0;                         // 率改写安全值 / Ratio rewritten to safe value
    fOscMarkDepthMm := 0.0;                         // 深度改写安全值 / Depth rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault          := TRUE;                        // 出口污染判故障 / Polluted outlet treated as fault
    nErrCode        := 7715;                        // 故障级：中间量或出口非有限 / Fault: non-finite intermediate or outlet
    bValid          := FALSE;
    fNegStripS      := 0.0;
    fNegStripRatio  := 0.0;
    fOscMarkDepthMm := 0.0;
ELSE
    fNegStripS      := _fCalcTmp;                   // 负滑脱时间唯一写点 [s] / Single write of negative strip time
    fNegStripRatio  := _fRatioTmp;                  // 负滑脱率唯一写点 [-] / Single write of ratio
    fOscMarkDepthMm := _fDepthTmp;                  // 振痕深度唯一写点 [mm] / Single write of mark depth
    bValid          := _bCalc;
    nErrCode        := _nCode;                      // 信息码出口 / Information code outlet
END_IF
FC_DL_CasterNegStripRatioCalc := bValid;            // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
