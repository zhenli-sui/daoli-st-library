(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltGradationPassCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 级配通过率与级配曲线。由 12 级筛孔的分级筛余率反算各级累计
 *                         通过率，再线性内插出 50 % 通过筛孔，归一化成级配指数，
 *                         并做单调性与端点包络判定。
 *                         工艺背景：沥青混合料的级配曲线是全配合比设计的骨架，筛余输入是从
 *                         抽提筛分试验倒推的，一旦某一级写错一个小数点，通过率曲线就会
 *                         出现"倒挂"（细筛通过率反而低于粗筛），这是抽提数据录错的第一
 *                         现场特征，必须在计算时就拦住而不是等到马歇尔试验。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 筛孔 [mm]，升序 0.075~26.5 共 12 级 ｜ 分级筛余率 [%]
 *                         通过率 [%] ｜ 级配指数 [-]（0..1 归一化位置）
 *                         50 % 通过筛孔 [mm] ｜ 筛余合计 [%]
 * 手算算例 (Example)    : 12 级筛孔升序，筛余率 {4,6,8,10,12,14,16,12,8,5,3,2} %，合计 100 %
 *                         ① 通过率(最大筛孔 26.5) = 100 - 0 = 100 %
 *                         ② 通过率(19.0) = 100 - 2 = 98 %，通过率(16.0) = 100 - 2 - 3 = 95 %
 *                         ③ 通过率(1.18) = 100 - 60 = 40 %，通过率(2.36) = 100 - 46 = 54 %
 *                         ④ 50 % 通过筛孔 = 1.18 + (50-40)/(54-40) x (2.36-1.18)
 *                            = 1.18 + 0.714286 x 1.18 = 2.022857 mm
 *                         ⑤ 级配指数 = (2.022857-0.075)/(26.5-0.075) = 1.947857/26.425
 *                            = 0.073713
 *                         ⑥ 全 12 级通过率单调不降且端点 4 % / 100 % → 包络判定通过
 * 错误码表 (Codes)      : 8001 信息级 通过率曲线倒挂（非单调）
 *                         8002 信息级 级配指数低于经验下限（偏粗）
 *                         8003 故障级 入参非有限（NaN/±Inf）
 *                         8004 故障级 组态域越界（筛孔非正、级数越界、筛余为负）
 *                         8005 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖 12 个筛孔 + 12 个筛余 ∪ 中间量 ∪ 12 个通过率
 *                         出口（三集合并集），故障侧全部模拟出口改写安全值；R22 意图量
 *                         先算后统一过闸再单点写出口；R7 数组下标全程用 INT；R4 内插分母
 *                         先判零；R23 头注 6 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 1/10
 *============================================================================*)
FUNCTION FC_DL_AsphaltGradationPassCalc : BOOL
VAR_INPUT
    afSieveMm   : ARRAY[1..12] OF REAL;  // 筛孔尺寸（升序）[mm]，下标 1..12 / Sieve sizes ascending [mm]
    afRetainPct : ARRAY[1..12] OF REAL;  // 各级筛余率 [%]，下标 1..12 / Retained percentage per class [percent]
    nSieveCnt   : INT := 12;             // 有效筛级数 [级]，2..12 / Effective sieve count
END_VAR
VAR_OUTPUT
    afPassPct      : ARRAY[1..12] OF REAL;  // 各级累计通过率 [%]，下标 1..12 / Cumulative passing [percent]
    fGradationMod  : REAL;                  // 级配指数 [-] / Gradation index
    bInEnvelope    : BOOL;                  // 包络判定（单调 + 端点）[-] / Envelope check
    bValid         : BOOL;                  // 结果可用 [-] / Result valid
    bFault         : BOOL;                  // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode       : INT;                   // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _afPassTmp : ARRAY[1..12] OF REAL;  // 通过率意图量 [%]，段 1 每拍清零 / Passing intent, cleared in segment 1
    _fSumRetain: REAL := 0.0;   // 筛余合计 [%] / Total retained percentage
    _fSuffix   : REAL := 0.0;   // 后缀筛余累加 [%] / Suffix retained accumulator
    _fSieve50  : REAL := 0.0;   // 50 % 通过筛孔 [mm] / 50 percent passing sieve size
    _fSp50Lo   : REAL := 0.0;   // 内插左端筛孔 [mm] / Interpolation lower sieve
    _fSp50Hi   : REAL := 0.0;   // 内插右端筛孔 [mm] / Interpolation upper sieve
    _fPctLo    : REAL := 0.0;   // 内插左端通过率 [%] / Interpolation lower passing
    _fPctHi    : REAL := 0.0;   // 内插右端通过率 [%] / Interpolation upper passing
    _fModTmp   : REAL := 0.0;   // 级配指数意图量 [-] / Gradation index intent
    _fSpan     : REAL := 0.0;   // 筛孔跨度 [mm] / Sieve span [mm]
    _nIdx      : INT  := 1;     // 筛级循环下标 [1..12] / Sieve loop index
    _nRevIdx   : INT  := 1;     // 反射下标（逆序访问用）[1..12] / Mirrored index for reverse access
    _nCode     : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFound    : BOOL := FALSE; // 找到内插区间标志 [-] / Interpolation interval found flag
    _bMonoOk   : BOOL := TRUE;  // 单调性标志 [-] / Monotonicity flag
    _bFin      : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc     : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_AGC_SIEVE_MAX : INT  := 12;     // 筛级数上限 [级] / Sieve count ceiling
    DL_AGC_SIEVE_MIN : INT  := 2;      // 筛级数下限 [级] / Sieve count floor
    DL_AGC_PCT_FULL  : REAL := 100.0;  // 通过率满值 [%] / Full passing percentage
    DL_AGC_PCT_HALF  : REAL := 50.0;   // 50 % 通过判据 [%] / Half passing criterion
    DL_AGC_SUM_TOL   : REAL := 1.0;    // 筛余合计容差 [%] / Total retained tolerance
    DL_AGC_MOD_MIN   : REAL := 0.05;   // 级配指数经验下限 [-] / Empirical gradation index floor
    DL_AGC_EPS       : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置：12 级通过率与级配指数全部取安全值 ----------------------*)
FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
    IF _nIdx <= DL_AGC_SIEVE_MAX THEN
        afPassPct[_nIdx]  := 0.0;                   // 通过率出口先清零 / Passing outlet cleared first
        _afPassTmp[_nIdx] := 0.0;                   // 通过率意图量清零 / Passing intent cleared
    END_IF
END_FOR
fGradationMod := 0.0;                               // 级配指数安全值 [-] / Safe gradation index
bInEnvelope   := FALSE;                             // 包络判定取安全侧 FALSE / Envelope flag defaults FALSE
bValid        := FALSE;                             // 可用标志预置无效 / Validity preset FALSE
bFault        := FALSE;                             // 故障标志预置 / Fault flag preset
nErrCode      := 0;                                 // 码值预置正常 / Code preset normal
_nCode        := 0;                                 // 内部码暂存清零 / Internal code staging cleared
_bCalc        := FALSE;                             // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸：12 个筛孔 + 12 个筛余全枚举（R272 引脚全覆盖） ------*)
_bFin := TRUE;
FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
    IF _nIdx <= DL_AGC_SIEVE_MAX THEN
        IF (afSieveMm[_nIdx] <> afSieveMm[_nIdx])
           OR ((afSieveMm[_nIdx] - afSieveMm[_nIdx]) <> (afSieveMm[_nIdx] - afSieveMm[_nIdx])) THEN
            _bFin := FALSE;                         // 筛孔非有限 / Non-finite sieve size
        END_IF
        IF (afRetainPct[_nIdx] <> afRetainPct[_nIdx])
           OR ((afRetainPct[_nIdx] - afRetainPct[_nIdx]) <> (afRetainPct[_nIdx] - afRetainPct[_nIdx])) THEN
            _bFin := FALSE;                         // 筛余非有限 / Non-finite retained percentage
        END_IF
    END_IF
END_FOR

(*--- 段 3｜组态域闸：级数在域、筛孔升序且为正、筛余非负 ----------------------*)
_bDom := (nSieveCnt >= DL_AGC_SIEVE_MIN) AND (nSieveCnt <= DL_AGC_SIEVE_MAX);
IF _bDom THEN
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF _nIdx <= nSieveCnt THEN
            IF afSieveMm[_nIdx] <= DL_AGC_EPS THEN
                _bDom := FALSE;                     // 筛孔必须为正 / Sieve size must be positive
            END_IF
            IF afRetainPct[_nIdx] < 0.0 THEN
                _bDom := FALSE;                     // 筛余不得为负 / Retained percentage must not be negative
            END_IF
            IF _nIdx >= 2 THEN
                IF afSieveMm[_nIdx] <= afSieveMm[_nIdx - 1] THEN
                    _bDom := FALSE;                 // 筛孔必须严格升序 / Sieve sizes must be strictly ascending
                END_IF
            END_IF
        END_IF
    END_FOR
END_IF

(*--- 段 4｜意图量计算：后缀累加得通过率 → 内插 50 % 筛孔 → 归一化指数 --------*)
IF _bFin AND _bDom THEN
    _fSumRetain := 0.0;
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF _nIdx <= nSieveCnt THEN
            _fSumRetain := _fSumRetain + afRetainPct[_nIdx];   // 筛余合计 [%]
        END_IF
    END_FOR
    _fSuffix := 0.0;                                // 后缀累加清零 / Suffix accumulator cleared
    (* 通过率 = 100 - 比该级更粗的所有级别的筛余合计。
       自最大筛孔向下累加，但循环变量保持正向递增，用反射下标 _nRevIdx 实现逆序访问
       （本库禁用 DOWNTO，故不用降序 FOR） *)
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF _nIdx <= nSieveCnt THEN
            _nRevIdx := nSieveCnt + 1 - _nIdx;      // 反射下标：1..n 映射到 n..1
            IF (_nRevIdx >= 1) AND (_nRevIdx <= DL_AGC_SIEVE_MAX) THEN
                _afPassTmp[_nRevIdx] := DL_AGC_PCT_FULL - _fSuffix;
                _fSuffix := _fSuffix + afRetainPct[_nRevIdx];
            END_IF
        END_IF
    END_FOR
    (* 50 % 通过筛孔线性内插：通过率随筛孔升序单调上升 *)
    _bFound := FALSE;
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF (_nIdx <= nSieveCnt - 1) AND (NOT _bFound) THEN
            IF (_afPassTmp[_nIdx] <= DL_AGC_PCT_HALF) AND (_afPassTmp[_nIdx + 1] >= DL_AGC_PCT_HALF) THEN
                _fSp50Lo := afSieveMm[_nIdx];
                _fSp50Hi := afSieveMm[_nIdx + 1];
                _fPctLo  := _afPassTmp[_nIdx];
                _fPctHi  := _afPassTmp[_nIdx + 1];
                _bFound  := TRUE;
            END_IF
        END_IF
    END_FOR
    IF _bFound THEN
        IF (_fPctHi - _fPctLo) > DL_AGC_EPS THEN
            _fSieve50 := _fSp50Lo + (DL_AGC_PCT_HALF - _fPctLo) / (_fPctHi - _fPctLo) * (_fSp50Hi - _fSp50Lo);
        ELSE
            _fSieve50 := _fSp50Lo;                  // 内插分母退化：取左端（安全侧） / Degenerate divisor, take the left end
        END_IF
    ELSE
        _fSieve50 := afSieveMm[1];                  // 未穿越 50 %：取最小筛孔 / No crossing, take the smallest sieve
    END_IF
    _fSpan := afSieveMm[nSieveCnt] - afSieveMm[1];  // 筛孔跨度 [mm] / Sieve span
    IF _fSpan > DL_AGC_EPS THEN
        _fModTmp := (_fSieve50 - afSieveMm[1]) / _fSpan;   // 归一化级配指数 [-]
    ELSE
        _fModTmp := 0.0;
    END_IF
    (* 单调性：通过率必须随筛孔升序不降 *)
    _bMonoOk := TRUE;
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF (_nIdx <= nSieveCnt - 1) THEN
            IF _afPassTmp[_nIdx] > (_afPassTmp[_nIdx + 1] + DL_AGC_EPS) THEN
                _bMonoOk := FALSE;                  // 出现倒挂 / Inversion detected
            END_IF
        END_IF
    END_FOR
    IF NOT _bMonoOk THEN
        _nCode := 8001;                             // 信息级：通过率曲线倒挂 / Info: passing curve inverted
    ELSIF _fModTmp < DL_AGC_MOD_MIN THEN
        _nCode := 8002;                             // 信息级：级配偏粗 / Info: gradation too coarse
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（12 个通过率元素 + 中间量） -----------------------*)
_bOutFin := (NOT ((_fSieve50 <> _fSieve50) OR (_fModTmp <> _fModTmp) OR (_fSpan <> _fSpan)
             OR (_fSumRetain <> _fSumRetain)))
            AND (NOT (((_fSieve50 - _fSieve50) <> (_fSieve50 - _fSieve50))
                   OR ((_fModTmp - _fModTmp) <> (_fModTmp - _fModTmp))
                   OR ((_fSpan - _fSpan) <> (_fSpan - _fSpan))
                   OR ((_fSumRetain - _fSumRetain) <> (_fSumRetain - _fSumRetain))));
FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
    IF _nIdx <= DL_AGC_SIEVE_MAX THEN
        IF (_afPassTmp[_nIdx] <> _afPassTmp[_nIdx])
           OR ((_afPassTmp[_nIdx] - _afPassTmp[_nIdx]) <> (_afPassTmp[_nIdx] - _afPassTmp[_nIdx])) THEN
            _bOutFin := FALSE;                      // 通过率元素非有限 / Non-finite passing element
        END_IF
    END_IF
END_FOR

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧全部模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 8003;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 8004;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid      := FALSE;
    bInEnvelope := FALSE;
    fGradationMod := 0.0;                           // 级配指数改写安全值 / Gradation index rewritten to safe value
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF _nIdx <= DL_AGC_SIEVE_MAX THEN
            afPassPct[_nIdx] := 0.0;                // 通过率改写安全值 / Passing rewritten to safe value
        END_IF
    END_FOR
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 8005;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid      := FALSE;
    bInEnvelope := FALSE;
    fGradationMod := 0.0;
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF _nIdx <= DL_AGC_SIEVE_MAX THEN
            afPassPct[_nIdx] := 0.0;
        END_IF
    END_FOR
ELSE
    FOR _nIdx := 1 TO DL_AGC_SIEVE_MAX DO
        IF _nIdx <= DL_AGC_SIEVE_MAX THEN
            afPassPct[_nIdx] := _afPassTmp[_nIdx];  // 通过率唯一写点 [%] / Single write of the passing percentage
        END_IF
    END_FOR
    fGradationMod := _fModTmp;                      // 级配指数唯一写点 [-] / Single write of the gradation index
    bInEnvelope   := _bMonoOk AND (ABS(_fSumRetain - DL_AGC_PCT_FULL) <= DL_AGC_SUM_TOL);  // 包络判定
    bValid        := _bCalc;
    nErrCode      := _nCode;
END_IF
FC_DL_AsphaltGradationPassCalc := bValid;           // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
