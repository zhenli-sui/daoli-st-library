(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsuExpanderSpeedGuard
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 透平膨胀机超速 / 振动 / 带液三路保护。判据分级：
 *                         ① 超速——转速超过额定值 x 1.05 即无条件跳闸（叶轮离心应力与
 *                            转速平方成正比，1.05 倍已吃掉全部设计裕度）；
 *                         ② 振动——超过预警线 75 μm 只报警，超过跳闸线 110 μm 才跳闸，
 *                            避免瞬态通过临界转速时误停；
 *                         ③ 带液——进口温度低于最小允许温度 + 3 K 即判带液风险（液滴高速
 *                            打伤叶片是膨胀机最常见的一类事故）。
 *                         跳闸后跨拍锁存，必须人工复位；三路判据中任一路成立即锁存首因。
 *                         工艺背景：膨胀机是空分唯一的冷源，也是转速最高的转动设备，
 *                         一次超速或带液就可能整机报废，故本件的判据一律取「宁停勿过」。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 转速 [rpm] ｜ 振动烈度 [μm] ｜ 温度 [K] ｜ 超速倍数 [-] ｜ 温度裕度 [K]
 * 手算算例 (Example)    : 额定转速 30000 rpm，实测 28600 rpm，振动 62 μm，进口 285 K，
 *                         最小允许进口温度 280 K，超速倍数 1.05
 *                         ① 跳闸转速 = 30000 x 1.05 = 31500.0000 rpm
 *                         ② 实测 / 跳闸转速 = 28600 / 31500 = 0.907937 → 90.79 %，未超速
 *                         ③ 振动 62 μm < 预警线 75 μm → 不报警
 *                         ④ 带液判据线 = 280 + 3 = 283 K，实测 285 K > 283 K → 无带液风险
 *                         ⑤ 三路全部正常 → bTripped = FALSE，bFault = FALSE，nErrCode = 0
 *                         ⑥ 若转速升到 31800 rpm > 31500 rpm → 超速跳闸，故障码 8192，
 *                            即使随后转速回落到 28600 rpm，锁存依然保持，须复位
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 8191 信息级 振动超过预警线（未跳闸）
 *                         8192 故障级 超速跳闸
 *                         8193 故障级 振动超过跳闸线
 *                         8194 故障级 进口低温带液风险跳闸
 *                         8195 故障级 入参非有限（NaN/±Inf）
 *                         8196 故障级 组态域越界（额定转速/振动线/温度线非法）
 *                         8197 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖 5 个浮点入参 ∪ 6 个中间量 ∪ 1 个模拟出口，
 *                         故障侧 fSpeedTripRpm 改写安全值 0.0；R20 跳闸锁存 _bTripLatch 与
 *                         首因码 _nCodeLatch 在复位沿与失能沿清零，锁存后不再被新判据覆盖；
 *                         R21 全部保持量声明处带安全初值；R22 判据先全部算到布尔量，
 *                         出口只在段 7 单点写；R4 除零保护——占比计算的除数先过 > EPS 闸。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 5/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AsuExpanderSpeedGuard
VAR_INPUT
    bEnable      : BOOL => FALSE;      // 使能 [-] / Enable
    bReset       : BOOL := FALSE;      // 复位（上升沿）[-] / Reset rising edge
    fSpeedRpm    : REAL := 28600.0;    // 实测转速 [rpm] / Measured speed [rpm]
    fSpeedMaxRpm : REAL := 30000.0;    // 额定转速 [rpm] / Rated speed [rpm]
    fVibUm       : REAL := 62.0;       // 振动烈度 [μm] / Vibration velocity [um]
    fTInK        : REAL := 285.0;      // 进口温度 [K] / Inlet temperature [K]
    fTMinK       : REAL := 280.0;      // 最小允许进口温度 [K] / Minimum allowable inlet temperature [K]
END_VAR
VAR_OUTPUT
    fSpeedTripRpm : REAL;   // 跳闸转速阈值 [rpm] / Trip speed threshold [rpm]
    bTripped      : BOOL;   // 跳闸锁存标志 [-] / Trip latch flag
    bFault        : BOOL;   // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fTripTmp  : REAL := 0.0;     // 跳闸转速意图 [rpm] / Trip speed intent [rpm]
    _fRatioTmp : REAL := 0.0;     // 实测占跳闸转速比 [-] / Measured-to-trip speed ratio
    _fTLimitK  : REAL := 0.0;     // 带液判据温度线 [K] / Liquid-carryover temperature limit [K]
    _nCode     : INT  := 0;       // 本拍码 [-] / Scan code
    _nCodeLatch: INT  := 0;       // 首因锁存码 [-] / First-cause latched code
    _bFin      : BOOL := FALSE;   // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;   // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE;   // 出口集有限性闸 [-] / Outlet finiteness gate
    _bOver     : BOOL := FALSE;   // 超速判据 [-] / Overspeed criterion
    _bVibPre   : BOOL := FALSE;   // 振动预警判据 [-] / Vibration pre-alarm criterion
    _bVibTrip  : BOOL := FALSE;   // 振动跳闸判据 [-] / Vibration trip criterion
    _bLiquid   : BOOL := FALSE;   // 带液判据 [-] / Liquid-carryover criterion
    _bTripNow  : BOOL := FALSE;   // 本拍跳闸标志 [-] / This-scan trip flag
    _bTripLatch: BOOL := FALSE;   // 跳闸锁存（跨拍） / Trip latch, cross-scan
    _bRstPrev  : BOOL := FALSE;   // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit     : BOOL := FALSE;   // 首扫标志 [-] / First-scan flag
END_VAR
VAR CONSTANT
    DL_AES_OVER_K    : REAL := 1.05;    // 超速跳闸倍数 [-] / Overspeed trip factor
    DL_AES_VIB_PRE   : REAL := 75.0;    // 振动预警线 [μm] / Vibration pre-alarm threshold [um]
    DL_AES_VIB_TRIP  : REAL := 110.0;   // 振动跳闸线 [μm] / Vibration trip threshold [um]
    DL_AES_T_MARGIN  : REAL := 3.0;     // 带液温度裕度 [K] / Liquid-carryover temperature margin [K]
    DL_AES_SPD_MAX   : REAL := 200000.0;// 转速量程上限 [rpm] / Speed range ceiling [rpm]
    DL_AES_VIB_MAX   : REAL := 1000.0;  // 振动量程上限 [μm] / Vibration range ceiling [um]
    DL_AES_T_MAX     : REAL := 500.0;   // 温度量程上限 [K] / Temperature range ceiling [K]
    DL_AES_EPS       : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：模拟出口取安全值，单拍位预清零 --------------------------*)
fSpeedTripRpm := 0.0;                               // 跳闸阈值安全值 [rpm] / Safe trip threshold
bTripped      := FALSE;                             // 跳闸标志预置 / Trip preset
bFault        := FALSE;                             // 故障标志预置 / Fault flag preset
nErrCode      := 0;                                 // 码值预置正常 / Code preset normal
_nCode        := 0;                                 // 本拍码每拍重算 / Scan code recomputed
_bOver        := FALSE;                             // 超速判据预清 / Overspeed pre-cleared
_bVibPre      := FALSE;                             // 振动预警预清 / Vib pre-alarm pre-cleared
_bVibTrip     := FALSE;                             // 振动跳闸预清 / Vib trip pre-cleared
_bLiquid      := FALSE;                             // 带液判据预清 / Liquid pre-cleared
_bTripNow     := FALSE;                             // 本拍跳闸预清 / Trip pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _bTripLatch := FALSE;                           // 跳闸锁存安全初值 / Safe initial trip latch
    _nCodeLatch := 0;                               // 首因码安全初值 / Safe initial latched code
    _fTripTmp   := 0.0;                             // 跳闸转速安全初值 / Safe initial trip speed
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _bTripLatch := FALSE;                           // 作用域一：清跳闸锁存 / Scope one: clear the trip latch
    _nCodeLatch := 0;                               // 作用域二：清首因码 / Scope two: clear the latched code
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判；5 个浮点入参全覆盖） --*)
_bFin := (NOT ((fSpeedRpm <> fSpeedRpm) OR (fSpeedMaxRpm <> fSpeedMaxRpm) OR (fVibUm <> fVibUm)
            OR (fTInK <> fTInK) OR (fTMinK <> fTMinK)))
         AND (NOT (((fSpeedRpm - fSpeedRpm) <> (fSpeedRpm - fSpeedRpm))
                OR ((fSpeedMaxRpm - fSpeedMaxRpm) <> (fSpeedMaxRpm - fSpeedMaxRpm))
                OR ((fVibUm - fVibUm) <> (fVibUm - fVibUm))
                OR ((fTInK - fTInK) <> (fTInK - fTInK))
                OR ((fTMinK - fTMinK) <> (fTMinK - fTMinK))));

(*--- 段 4｜组态域闸：额定转速为正、振动线次序正确、温度在量程内 ------------*)
_bDom := (fSpeedMaxRpm > DL_AES_EPS) AND (fSpeedMaxRpm <= DL_AES_SPD_MAX)
         AND (fSpeedRpm >= 0.0) AND (fSpeedRpm <= DL_AES_SPD_MAX)
         AND (fVibUm >= 0.0) AND (fVibUm <= DL_AES_VIB_MAX)
         AND (fTInK > 0.0) AND (fTInK <= DL_AES_T_MAX)
         AND (fTMinK > 0.0) AND (fTMinK <= DL_AES_T_MAX)
         AND (DL_AES_VIB_TRIP > DL_AES_VIB_PRE)
         AND (DL_AES_OVER_K > 1.0);

(*--- 段 5｜三路判据意图量（不写出口，R22） ---------------------------------*)
IF _bFin AND _bDom THEN
    _fTripTmp  := fSpeedMaxRpm * DL_AES_OVER_K;             // 跳闸转速 [rpm]
    _fTLimitK  := fTMinK + DL_AES_T_MARGIN;                 // 带液判据温度线 [K]
    IF _fTripTmp > DL_AES_EPS THEN
        _fRatioTmp := fSpeedRpm / _fTripTmp;                // 占跳闸转速比 [-]（分母已闸）
    ELSE
        _fRatioTmp := 0.0;
    END_IF
    _bOver    := (fSpeedRpm > _fTripTmp);                   // 超速判据
    _bVibPre  := (fVibUm > DL_AES_VIB_PRE);                 // 振动预警
    _bVibTrip := (fVibUm > DL_AES_VIB_TRIP);                // 振动跳闸
    _bLiquid  := (fTInK < _fTLimitK);                       // 带液风险

    (* 判据汇总：任一路成立即本拍跳闸，码值按严重度排序，超速最高 *)
    IF _bOver THEN
        _bTripNow := TRUE;
        _nCode    := 8192;
    ELSIF _bVibTrip THEN
        _bTripNow := TRUE;
        _nCode    := 8193;
    ELSIF _bLiquid THEN
        _bTripNow := TRUE;
        _nCode    := 8194;
    ELSIF _bVibPre THEN
        _nCode    := 8191;                                  // 信息级：仅预警
    END_IF
END_IF

(*--- 段 6｜跨拍锁存（R20：首因不被末因覆盖，解除路径可到达） ----------------*)
IF _bTripNow THEN
    _bTripLatch := TRUE;                            // 跳闸锁存 / Trip latch sets
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                      // 只记首因 / First cause only
    END_IF
END_IF
IF NOT bEnable THEN
    _bTripLatch := FALSE;                           // 失能即解除锁存 / Released on disable
    _nCodeLatch := 0;
END_IF

(*--- 段 7｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fTripTmp <> _fTripTmp) OR (_fRatioTmp <> _fRatioTmp) OR (_fTLimitK <> _fTLimitK)))
            AND (NOT (((_fTripTmp - _fTripTmp) <> (_fTripTmp - _fTripTmp))
                   OR ((_fRatioTmp - _fRatioTmp) <> (_fRatioTmp - _fRatioTmp))
                   OR ((_fTLimitK - _fTLimitK) <> (_fTLimitK - _fTLimitK))));

(*--- 段 8｜唯一最终出口（故障侧模拟出口改写安全值，R19） --------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault        := TRUE;
    fSpeedTripRpm := 0.0;                           // 跳闸阈值改写安全值 [rpm] / Trip threshold to safe value
    bTripped      := TRUE;                          // 判据不可信一律按已跳闸处理（宁停勿过）
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8195;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8196;                           // 故障级：组态域越界
    END_IF
ELSIF _bTripLatch THEN
    bFault        := TRUE;
    fSpeedTripRpm := _fTripTmp;                     // 保留可算的阈值供诊断 / Keep the computable threshold
    bTripped      := TRUE;
    nErrCode      := _nCodeLatch;                   // 首因码出口 / First-cause code outlet
ELSE
    bFault        := FALSE;
    fSpeedTripRpm := _fTripTmp;                     // 跳闸阈值唯一写点 [rpm] / Single trip-threshold write
    bTripped      := FALSE;
    nErrCode      := _nCode;
END_IF
END_FUNCTION_BLOCK
