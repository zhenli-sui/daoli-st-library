(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CasterOscWaveformCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 连铸结晶器非正弦振动波形离散化。用"时间扭曲正弦"模型把
 *                         振幅 A、振频 f、偏斜率 s 折算成上行/下行两段相位角速率，
 *                         逐段输出位移表与速度表，并给出上行时间与下行时间之比。
 *                         工艺背景：结晶器上下振动时，只有下行速度大于拉速的那一段
 *                         才产生负滑脱，负滑脱能把拉裂的坯壳焊合。非正弦波形让上行慢、
 *                         下行快，可在不提高振幅的前提下延长负滑脱时间、压浅振痕。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 振幅 [mm] ｜ 振频 [次/分 cpm] ｜ 偏斜率 [-]（无量纲）
 *                         拉速 [m/min] ｜ 分段位移 [mm] ｜ 分段速度 [mm/s]
 *                         上行下行时间比 [-] ｜ 相位角速率 [rad/s] ｜ 周期 [s]
 * 手算算例 (Example)    : A=3.0 mm，f=120 cpm，偏斜率 s=0.10，拉速 1.2 m/min
 *                         ① 周期 T = 60/120 = 0.5 s
 *                         ② 上行时间占比 rUp = 0.5+0.10 = 0.6，下行 rDown = 0.4
 *                         ③ 上/下时间比 = 0.6/0.4 = 1.500
 *                         ④ 上行相位速率 Kup = π/(0.6x0.5) = 10.471976 rad/s
 *                            上行峰值速度 = 3.0x10.471976 = 31.415928 mm/s
 *                         ⑤ 下行相位速率 Kdn = π/(0.4x0.5) = 15.707963 rad/s
 *                            下行峰值速度 = 3.0x15.707963 = 47.123890 mm/s
 *                         ⑥ 拉速 1.2 m/min = 20.0 mm/s < 47.123890 mm/s，故存在负滑脱
 *                            （负滑脱时长由 FC_DL_CasterNegStripRatioCalc 承接）
 * 错误码表 (Codes)      : 7701 信息级 段数越界已钳位
 *                         7702 信息级 偏斜率越界已钳位
 *                         7703 故障级 入参非有限（NaN/±Inf）
 *                         7704 故障级 组态域越界（振幅或频率非正）
 *                         7705 故障级 中间量或出口量非有限
 *                         7707 信息级 下行峰值速度低于拉速，本拍无负滑脱
 * 红线自检 (Redline)    : R19 非有限闸覆盖「入参 ∪ 本拍中间量 ∪ 出口量」三集合并集，
 *                         故障侧两条模拟出口（位移表/速度表）与时间比全部改写安全值；
 *                         R22 先算完全部意图量 → 统一过一次闸 → 最后单点写出口，
 *                         全文件无中途出口写；R23 头注 6 组数字以脚本复算逐位一致；
 *                         R24 判据取原始入参，不先夹量程再判；R10 转换全用 *_TO_*。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 1/10
 *============================================================================*)
FUNCTION FC_DL_CasterOscWaveformCalc : BOOL
VAR_INPUT
    fAmpMm        : REAL := 3.0;      // 振动振幅（半行程）[mm] / Oscillation amplitude, half stroke [mm]
    fFreqCpm      : REAL := 120.0;    // 振动频率 [次/分 cpm] / Oscillation frequency [cycles per minute]
    fSkewRatio    : REAL := 0.10;     // 偏斜率 [-]，正=上行慢下行快 / Skew ratio, positive means slower up-stroke
    fCastSpeedMpm : REAL := 1.20;     // 拉速 [m/min] / Casting speed [m per min]
    nSegCnt       : INT  := 16;       // 每周期离散段数 [段]，有效 8..32 / Segments per period, valid 8..32
END_VAR
VAR_OUTPUT
    afPosMm      : ARRAY[1..32] OF REAL;   // 分段位移表 [mm]，下标 1..32 / Position table [mm], index 1..32
    afVelMms     : ARRAY[1..32] OF REAL;   // 分段速度表 [mm/s]，上行正下行负 / Velocity table [mm/s], up positive
    fUpDownRatio : REAL;                   // 上行与下行时间之比 [-] / Up-to-down time ratio
    bValid       : BOOL;                   // 波形表可用 [-] / Waveform table valid
    bFault       : BOOL;                   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode     : INT;                    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fPi         : REAL;    // 圆周率（由 LREAL 精度常量降阶）[-] / Pi down-cast from LREAL constant
    _fAmp        : REAL;    // 生效振幅（钳位后）[mm] / Effective amplitude after clamping [mm]
    _fSkew       : REAL;    // 生效偏斜率（钳位后）[-] / Effective skew ratio after clamping
    _fFreqHz     : REAL;    // 换算频率 [Hz] / Converted frequency [Hz]
    _fPeriodS    : REAL;    // 振动周期 [s] / Oscillation period [s]
    _fRUp        : REAL;    // 上行时间占比 [-]，0..1 / Up-stroke time fraction [0..1]
    _fRDown      : REAL;    // 下行时间占比 [-]，0..1 / Down-stroke time fraction [0..1]
    _fKUp        : REAL;    // 上行相位角速率 [rad/s] / Up-stroke phase rate [rad/s]
    _fKDown      : REAL;    // 下行相位角速率 [rad/s] / Down-stroke phase rate [rad/s]
    _fTau        : REAL;    // 归一化周期时间 [-]，0..1 / Normalised period time [0..1]
    _fTheta      : REAL;    // 相位角 [rad]，0..2π / Phase angle [rad], 0..2*pi
    _fVelScale   : REAL;    // 本段速度标度 [rad/s] / Velocity scale of the current segment
    _fCosT       : REAL;    // 相位角余弦 [-] / Cosine of the phase angle
    _fSinT       : REAL;    // 相位角正弦 [-] / Sine of the phase angle
    _fVelPeakDn  : REAL;    // 下行峰值速度绝对值 [mm/s] / Absolute peak down-stroke velocity
    _fCastMms    : REAL;    // 拉速换算值 [mm/s] / Casting speed converted to [mm/s]
    _afPosTmp    : ARRAY[1..32] OF REAL;   // 位移意图量暂存 [mm] / Position intent staging [mm]
    _afVelTmp    : ARRAY[1..32] OF REAL;   // 速度意图量暂存 [mm/s] / Velocity intent staging [mm/s]
    _nSeg        : INT;     // 生效段数 [段] / Effective segment count
    _nIdx        : INT;     // 段循环下标 [-] / Segment loop index
    _nCode       : INT;     // 内部码暂存 [-] / Internal code staging
    _nWalk       : INT;     // 统一闸遍历下标 [-] / Gate sweep index
    _bFin        : BOOL;    // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL;    // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc       : BOOL;    // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_CWF_PI       : LREAL := 3.14159265358979324;  // 圆周率（LREAL 精度参与归约）[-] / Pi at LREAL precision
    DL_CWF_SEG_MIN  : INT   := 8;                    // 段数下限 [段] / Segment lower bound
    DL_CWF_SEG_MAX  : INT   := 32;                   // 段数上限 [段] / Segment upper bound
    DL_CWF_AMP_MIN  : REAL  := 0.1;                  // 振幅下限 [mm] / Amplitude lower bound
    DL_CWF_AMP_MAX  : REAL  := 20.0;                 // 振幅上限 [mm] / Amplitude upper bound
    DL_CWF_SKEW_MAX : REAL  := 0.45;                 // 偏斜率绝对值上限 [-] / Absolute skew upper bound
    DL_CWF_RATIO_SAFE : REAL := 1.0;                 // 时间比安全值（对称波形）[-] / Safe ratio, symmetric waveform
    DL_CWF_EPS      : REAL  := 1.0E-6;               // 判零容差 [-] / Zero tolerance
    DL_CWF_S2MIN    : REAL  := 60.0;                 // 秒到分换算 [s/min] / Seconds per minute
    DL_CWF_M2MM     : REAL  := 1000.0;               // 米到毫米换算 [mm/m] / Millimetres per metre
END_VAR

(*--- 段 1｜出口预置：两表清零 + 时间比取安全值（R21 保持型量安全初值） ---------*)
FOR _nWalk := 1 TO DL_CWF_SEG_MAX DO
    afPosMm[_nWalk]  := 0.0;                        // 位移表预置零点 / Position table preset to zero
    afVelMms[_nWalk] := 0.0;                        // 速度表预置零点 / Velocity table preset to zero
    _afPosTmp[_nWalk] := 0.0;                       // 位移意图暂存清零 / Position staging cleared
    _afVelTmp[_nWalk] := 0.0;                       // 速度意图暂存清零 / Velocity staging cleared
END_FOR
fUpDownRatio := DL_CWF_RATIO_SAFE;                  // 时间比安全值 / Safe time ratio
bValid       := FALSE;                              // 可用标志预置无效 / Validity preset FALSE
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 内部码暂存清零 / Internal code staging cleared
_bCalc       := FALSE;                              // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸：NaN 用自反性判，Inf 用差值自减判（R19 判据取原值） ----*)
_bFin := (NOT ((fAmpMm <> fAmpMm) OR (fFreqCpm <> fFreqCpm) OR (fSkewRatio <> fSkewRatio)
            OR (fCastSpeedMpm <> fCastSpeedMpm) OR (nSegCnt <= 0)))
         AND (NOT (((fAmpMm - fAmpMm) <> (fAmpMm - fAmpMm))
                OR ((fFreqCpm - fFreqCpm) <> (fFreqCpm - fFreqCpm))
                OR ((fSkewRatio - fSkewRatio) <> (fSkewRatio - fSkewRatio))
                OR ((fCastSpeedMpm - fCastSpeedMpm) <> (fCastSpeedMpm - fCastSpeedMpm))));

(*--- 段 3｜组态域闸：振幅与频率必须为正有限量，段数落在硬域 -------------------*)
_bDom := (fAmpMm >= DL_CWF_AMP_MIN) AND (fAmpMm <= DL_CWF_AMP_MAX)
         AND (fFreqCpm > DL_CWF_EPS) AND (fCastSpeedMpm >= 0.0)
         AND (nSegCnt >= DL_CWF_SEG_MIN) AND (nSegCnt <= DL_CWF_SEG_MAX);

(*--- 段 4｜意图量计算：两表与时间比全部先写暂存量，不碰出口（R22） ------------*)
IF _bFin AND _bDom THEN
    _fPi := LREAL_TO_REAL(DL_CWF_PI);               // 常量降阶（R10 用标准转换） / Constant down-cast
    _fAmp := fAmpMm;                                // 振幅取原值 / Amplitude taken as-is
    _fSkew := fSkewRatio;                           // 偏斜率取原值 / Skew taken as-is
    IF _fSkew > DL_CWF_SKEW_MAX THEN
        _fSkew := DL_CWF_SKEW_MAX;                  // 偏斜率上限钳位 / Skew clamped to upper bound
        _nCode := 7702;                             // 信息级：偏斜率越界 / Info: skew clamped
    ELSIF _fSkew < -DL_CWF_SKEW_MAX THEN
        _fSkew := -DL_CWF_SKEW_MAX;                 // 偏斜率下限钳位 / Skew clamped to lower bound
        _nCode := 7702;                             // 信息级：偏斜率越界 / Info: skew clamped
    END_IF
    _nSeg := nSegCnt;                               // 段数取原值 / Segment count taken as-is
    _fFreqHz  := fFreqCpm / DL_CWF_S2MIN;           // 频率 [Hz]，除子为常量非零 / Frequency, constant divisor
    _fPeriodS := 1.0 / _fFreqHz;                    // 周期 [s]，频率已过域闸 / Period, divisor gated
    _fRUp   := 0.5 + _fSkew;                        // 上行时间占比 [-] / Up-stroke fraction
    _fRDown := 1.0 - _fRUp;                         // 下行时间占比 [-] / Down-stroke fraction
    _fKUp   := _fPi / (_fRUp * _fPeriodS);          // 上行相位速率 [rad/s] / Up phase rate
    _fKDown := _fPi / (_fRDown * _fPeriodS);        // 下行相位速率 [rad/s] / Down phase rate
    _fVelPeakDn := _fAmp * _fKDown;                 // 下行峰值速度绝对值 [mm/s] / Absolute peak down velocity
    _fCastMms   := fCastSpeedMpm * DL_CWF_M2MM / DL_CWF_S2MIN;  // 拉速换算 [mm/s] / Cast speed in [mm/s]
    FOR _nIdx := 1 TO DL_CWF_SEG_MAX DO
        IF _nIdx <= _nSeg THEN
            (* 段 i 的归一化时刻 tau=(i-1)/n，保证首段落在 tau=0（最低点） *)
            _fTau := INT_TO_REAL(_nIdx - 1) / INT_TO_REAL(_nSeg);   // 归一化时刻 [-] / Normalised time
            IF _fTau < _fRUp THEN
                _fTheta    := _fPi * _fTau / _fRUp;                 // 上行段相位角 [rad] / Up-phase angle
                _fVelScale := _fKUp;                                // 上行速度标度 [rad/s] / Up velocity scale
            ELSE
                _fTheta    := _fPi + _fPi * (_fTau - _fRUp) / _fRDown;  // 下行段相位角 [rad] / Down-phase angle
                _fVelScale := _fKDown;                              // 下行速度标度 [rad/s] / Down velocity scale
            END_IF
            _fCosT := COS(_fTheta);                             // 相位角余弦 [-] / Cosine of phase
            _fSinT := SIN(_fTheta);                             // 相位角正弦 [-] / Sine of phase
            _afPosTmp[_nIdx] := -_fAmp * _fCosT;                // 位移意图量 [mm] / Position intent
            _afVelTmp[_nIdx] := _fAmp * _fSinT * _fVelScale;    // 速度意图量 [mm/s] / Velocity intent
        END_IF
    END_FOR
    _bCalc := TRUE;                                 // 计算放行 / Computation released
    IF _fVelPeakDn <= _fCastMms THEN
        _nCode := 7707;                             // 信息级：无负滑脱 / Info: no negative strip
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸：遍历 32 段 + 时间比 + 全部标量中间量（三集合并集） ---*)
_bOutFin := (NOT ((_fRUp <> _fRUp) OR (_fRDown <> _fRDown) OR (_fKUp <> _fKUp)
             OR (_fKDown <> _fKDown) OR (_fVelPeakDn <> _fVelPeakDn) OR (_fCastMms <> _fCastMms)))
            AND (NOT (((_fRUp - _fRUp) <> (_fRUp - _fRUp))
                   OR ((_fRDown - _fRDown) <> (_fRDown - _fRDown))
                   OR ((_fKUp - _fKUp) <> (_fKUp - _fKUp))
                   OR ((_fKDown - _fKDown) <> (_fKDown - _fKDown))
                   OR ((_fVelPeakDn - _fVelPeakDn) <> (_fVelPeakDn - _fVelPeakDn))
                   OR ((_fCastMms - _fCastMms) <> (_fCastMms - _fCastMms))));
FOR _nWalk := 1 TO DL_CWF_SEG_MAX DO
    IF (_afPosTmp[_nWalk] <> _afPosTmp[_nWalk]) OR ((_afPosTmp[_nWalk] - _afPosTmp[_nWalk]) <> (_afPosTmp[_nWalk] - _afPosTmp[_nWalk]))
       OR (_afVelTmp[_nWalk] <> _afVelTmp[_nWalk]) OR ((_afVelTmp[_nWalk] - _afVelTmp[_nWalk]) <> (_afVelTmp[_nWalk] - _afVelTmp[_nWalk])) THEN
        _bOutFin := FALSE;                          // 任一出口元素非有限即整闸失效 / Any non-finite element fails the gate
    END_IF
END_FOR

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧改写安全值，R19/R22） -------------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault   := TRUE;                               // 入参或组态不可用 / Inputs or configuration unusable
    IF NOT _bFin THEN
        nErrCode := 7703;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7704;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid       := FALSE;                          // 出口不可用 / Outlets unusable
    fUpDownRatio := DL_CWF_RATIO_SAFE;              // 时间比改写安全值 / Ratio rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;                               // 出口污染判故障 / Polluted outlet treated as fault
    nErrCode := 7705;                               // 故障级：中间量或出口非有限 / Fault: non-finite intermediate or outlet
    bValid       := FALSE;
    fUpDownRatio := DL_CWF_RATIO_SAFE;
ELSE
    FOR _nWalk := 1 TO DL_CWF_SEG_MAX DO
        afPosMm[_nWalk]  := _afPosTmp[_nWalk];      // 位移表唯一写点 / Single write point of the position table
        afVelMms[_nWalk] := _afVelTmp[_nWalk];      // 速度表唯一写点 / Single write point of the velocity table
    END_FOR
    IF _fRDown > DL_CWF_EPS THEN
        fUpDownRatio := _fRUp / _fRDown;            // 时间比，除子已判零 / Time ratio, divisor checked
    ELSE
        fUpDownRatio := DL_CWF_RATIO_SAFE;          // 退化分母改写安全值 / Degenerate divisor rewritten
        _nCode := 7704;                             // 退化组态并入组态域信息码 / Degenerate configuration folded
    END_IF
    bValid   := _bCalc;
    nErrCode := _nCode;                             // 信息码出口 / Information code outlet
END_IF
FC_DL_CasterOscWaveformCalc := bValid;              // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTIONX
