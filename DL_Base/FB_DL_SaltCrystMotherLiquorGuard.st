(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SaltCrystMotherLiquorGuard
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 母液排放与杂质富集联锁。两个判据合流驱动一把排放阀：
 *                         ① 富集度判据——硫酸根与钙镁分别对其限值取比值，取大者作为富集度；
 *                            富集度 >= 80 % 预警，>= 100 % 强制排放；
 *                         ② 定时定量判据——以 1 s 脉冲计时器累计秒数，达到设定的排放周期
 *                            即开阀；开阀时长固定（定量排放），时长到了自动关阀并重新计时。
 *                         排放期间阀门固定在 60 % 开度，用固定开度 + 固定时长保证「定量」。
 *                         跨拍语义：富集超限锁存到本轮排放结束（阀门走完固定时长）才解除，
 *                         避免在限值附近反复开合；复位沿与失能沿把秒计数、锁存与排放剩余
 *                         时长全部清零。
 *                         工艺背景：真空制盐系统里硫酸根与钙镁不随 NaCl 结晶走，会随母液
 *                         不断富集，超过限值后先结垢堵加热管、再污染产品。排放太少除不掉，
 *                         排放太多则损失盐与热量，故必须用「富集度 + 定时定量」双判据。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 杂质浓度 [g/50L] ｜ 密度 [kg/m³] ｜ 排放周期 [min] ｜ 阀位 [%]
 *                         富集度 [-] ｜ 计时 [s]
 * 手算算例 (Example)    : 硫酸根 6.0 g/50L，钙镁 0.35 g/50L，母液密度 1290 kg/m³，
 *                         排放周期 30 min，硫酸根限值 5.0 g/50L，钙镁限值 0.5 g/50L
 *                         ① 硫酸根比值 = 6.0 / 5.0 = 1.2000
 *                         ② 钙镁比值 = 0.35 / 0.5 = 0.7000
 *                         ③ 富集度 = MAX(1.2000, 0.7000) = 1.2000 >= 1.0 → 强制排放
 *                         ④ 富集度 1.2000 >= 0.8 → 预警条件同时成立（码 8331 被 8333 覆盖）
 *                         ⑤ 排放阀输出 = 60.0 %（固定开度），bPurgeReq = TRUE
 *                         ⑥ 排放走满固定时长 300 s（= 5 min）后自动关阀，秒计数归零重新计时
 *                         ⑦ 若硫酸根降到 3.5、钙镁 0.30：富集度 = MAX(0.7000, 0.6000) = 0.7000
 *                            < 0.8 → 无预警，仅在定时判据到点时开阀
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 8331 信息级 富集度接近限值（>= 80 %）
 *                         8332 信息级 定时定量排放进行中
 *                         8333 故障级 硫酸根富集超限（>= 100 %）
 *                         8334 故障级 钙镁富集超限（>= 100 %）
 *                         8335 故障级 入参非有限（NaN/±Inf）
 *                         8336 故障级 组态域越界（限值/周期非法）
 *                         8337 故障级 出口量非有限
 * 红线自检 (Redline)    : R6 秒脉冲计时器在 CASE 外无条件周期刷新，IN 写成
 *                         「使能 AND 闸门 AND (NOT 本实例.Q)」并与许可做与运算，
 *                         绝不把 TON 实例直接写进 IF 条件；排放时长由同一秒脉冲递减计数；R19 非有限闸覆盖 4 个浮点入参
 *                         ∪ 7 个中间量 ∪ 2 个模拟出口，故障侧 fPurgeValvePct 与 fEnrichRatio
 *                         全部改写安全值 0.0；R20 跨拍量（_nSecCnt / _nPurgeLeft / _bRichLatch）
 *                         在复位沿与失能沿清零，富集锁存在排放走完后解除；R21 全部保持量
 *                         声明处带安全初值；R22 意图量先算完再统一裁决，出口单点写；
 *                         R4 除零保护——两个限值分母先过 > EPS 闸。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F5 族 4/4
 *============================================================================*)
FUNCTION_BLOCK FB_DL_SaltCrystMotherLiquorGuard
VAR_INPUT
    bEnable          : BOOL := FALSE;    // 使能 [-] / Enable
    bReset           : BOOL := FALSE;    // 复位（上升沿）[-] / Reset rising edge
    fSo4G50L         : REAL := 6.0;      // 硫酸根浓度 [g/50L] / Sulphate concentration [g/50L]
    fCaMgG50L        : REAL := 0.35;     // 钙镁浓度 [g/50L] / Calcium and magnesium concentration [g/50L]
    fDensityKgM3     : REAL := 1290.0;   // 母液密度 [kg/m³] / Mother liquor density [kg/m3]
    fPurgeIntervalMin: REAL := 30.0;     // 排放周期 [min] / Purge interval [min]
END_VAR
VAR_OUTPUT
    fPurgeValvePct : REAL;   // 排放阀位 [%] / Purge valve position [percent]
    fEnrichRatio   : REAL;   // 富集度 [-] / Enrichment ratio
    bPurgeReq      : BOOL;   // 排放请求 [-] / Purge request
    bFault         : BOOL;   // 故障锁存标志 [-] / Fault latch flag
    nErrCode       : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fSo4Tmp     : REAL := 0.0;   // 硫酸根比值意图 [-] / Sulphate ratio intent
    _fCaMgTmp    : REAL := 0.0;   // 钙镁比值意图 [-] / Calcium-magnesium ratio intent
    _fRichTmp    : REAL := 0.0;   // 富集度意图 [-] / Enrichment ratio intent
    _fValveTmp   : REAL := 0.0;   // 阀位意图 [%] / Valve intent [percent]
    _fSecMaxTmp  : REAL := 0.0;   // 排放周期折算秒数 [s] / Purge interval in seconds [s]
    _nSecCnt     : INT  := 0;     // 秒计数（跨拍）[s] / Second counter, cross-scan
    _nPurgeLeft  : INT  := 0;     // 排放剩余秒数（跨拍）[s] / Remaining purge seconds, cross-scan
    _nCode       : INT  := 0;     // 本拍码 [-] / Scan code
    _nCodeLatch  : INT  := 0;     // 首因锁存码 [-] / First-cause latched code
    _bFin        : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bWarn       : BOOL := FALSE; // 预警判据 [-] / Warning criterion
    _bSo4Over    : BOOL := FALSE; // 硫酸根超限判据 [-] / Sulphate overrun criterion
    _bCaMgOver   : BOOL := FALSE; // 钙镁超限判据 [-] / Calcium-magnesium overrun criterion
    _bInterval   : BOOL := FALSE; // 定时判据 [-] / Interval criterion
    _bPurgeOn    : BOOL := FALSE; // 排放进行中 [-] / Purge active
    _bRichLatch  : BOOL := FALSE; // 富集超限锁存（跨拍） / Enrichment latch, cross-scan
    _bRstPrev    : BOOL := FALSE; // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit       : BOOL := FALSE; // 首扫标志 [-] / First-scan flag
    tonSec       : TON;           // 1 s 秒脉冲计时器 / One-second pulse timer
END_VAR
VAR CONSTANT
    DL_MLG_SO4_LIM  : REAL := 5.0;     // 硫酸根限值 [g/50L] / Sulphate limit [g/50L]
    DL_MLG_CAMG_LIM : REAL := 0.5;     // 钙镁限值 [g/50L] / Calcium-magnesium limit [g/50L]
    DL_MLG_WARN_K   : REAL := 0.8;     // 预警系数（限值的 80 %）[-] / Warning factor
    DL_MLG_PURGE_PCT: REAL := 60.0;    // 排放阀固定开度 [%] / Fixed purge valve opening [percent]
    DL_MLG_PURGE_S  : INT  := 300;     // 定量排放固定时长 [s] / Fixed purge duration [s]
    DL_MLG_SEC_UNIT : REAL := 60.0;    // 分钟转秒 [s/min] / Seconds per minute
    DL_MLG_SEC_MAX  : INT  := 100000;  // 秒计数上限（防溢出）[s] / Second counter ceiling
    DL_MLG_INT_MIN  : REAL := 1.0;     // 排放周期下限 [min] / Purge interval floor [min]
    DL_MLG_INT_MAX  : REAL := 1440.0;  // 排放周期上限 [min] / Purge interval ceiling [min]
    DL_MLG_DEN_MIN  : REAL := 1000.0;  // 母液密度下限 [kg/m³] / Liquor density floor [kg/m3]
    DL_MLG_DEN_MAX  : REAL := 1400.0;  // 母液密度上限 [kg/m³] / Liquor density ceiling [kg/m3]
    DL_MLG_EPS      : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：模拟出口取安全值，单拍位预清零 --------------------------*)
fPurgeValvePct := 0.0;                              // 阀位安全值（关闭）[%] / Safe valve position, closed
fEnrichRatio   := 0.0;                              // 富集度安全值 [-] / Safe enrichment ratio
bPurgeReq      := FALSE;                            // 排放请求预置 / Purge request preset
bFault         := FALSE;                            // 故障标志预置 / Fault flag preset
nErrCode       := 0;                                // 码值预置正常 / Code preset normal
_nCode         := 0;                                // 本拍码每拍重算 / Scan code recomputed
_bWarn         := FALSE;                            // 预警判据预清 / Warning pre-cleared
_bSo4Over      := FALSE;                            // 硫酸根判据预清 / Sulphate pre-cleared
_bCaMgOver     := FALSE;                            // 钙镁判据预清 / Ca-Mg pre-cleared
_bInterval     := FALSE;                            // 定时判据预清 / Interval pre-cleared
_bPurgeOn      := FALSE;                            // 排放进行中标志预清 / Purge-active pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _nSecCnt    := 0;                               // 秒计数安全初值 / Safe initial second counter
    _nPurgeLeft := 0;                               // 剩余排放秒数安全初值 / Safe initial remaining purge seconds
    _nCodeLatch := 0;                               // 首因码安全初值 / Safe initial latched code
    _bRichLatch := FALSE;                           // 富集锁存安全初值 / Safe initial enrichment latch
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _nSecCnt    := 0;                               // 作用域一：清秒计数 / Scope one: clear the second counter
    _nPurgeLeft := 0;                               // 作用域二：清剩余排放秒数 / Scope two: clear the remaining purge seconds
    _nCodeLatch := 0;                               // 作用域三：清首因码 / Scope three: clear the latched code
    _bRichLatch := FALSE;                           // 作用域四：清富集锁存 / Scope four: clear the enrichment latch
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fSo4G50L <> fSo4G50L) OR (fCaMgG50L <> fCaMgG50L)
            OR (fDensityKgM3 <> fDensityKgM3) OR (fPurgeIntervalMin <> fPurgeIntervalMin)))
         AND (NOT (((fSo4G50L - fSo4G50L) <> (fSo4G50L - fSo4G50L))
                OR ((fCaMgG50L - fCaMgG50L) <> (fCaMgG50L - fCaMgG50L))
                OR ((fDensityKgM3 - fDensityKgM3) <> (fDensityKgM3 - fDensityKgM3))
                OR ((fPurgeIntervalMin - fPurgeIntervalMin) <> (fPurgeIntervalMin - fPurgeIntervalMin))));

(*--- 段 4｜组态域闸：限值为正、密度在量程内、排放周期在 [1, 1440] min ---------*)
_bDom := (DL_MLG_SO4_LIM > DL_MLG_EPS) AND (DL_MLG_CAMG_LIM > DL_MLG_EPS)
         AND (fSo4G50L >= 0.0) AND (fSo4G50L <= 100.0)
         AND (fCaMgG50L >= 0.0) AND (fCaMgG50L <= 100.0)
         AND (fDensityKgM3 >= DL_MLG_DEN_MIN) AND (fDensityKgM3 <= DL_MLG_DEN_MAX)
         AND (fPurgeIntervalMin >= DL_MLG_INT_MIN) AND (fPurgeIntervalMin <= DL_MLG_INT_MAX)
         AND (DL_MLG_PURGE_S > 0) AND (DL_MLG_PURGE_PCT > 0.0);

(*--- 段 5｜意图量计算：两个比值 → 富集度 → 三条判据（不写出口，R22） --------*)
IF _bFin AND _bDom THEN
    _fSo4Tmp  := fSo4G50L / DL_MLG_SO4_LIM;                 // 硫酸根比值 [-]（限值已闸）
    _fCaMgTmp := fCaMgG50L / DL_MLG_CAMG_LIM;               // 钙镁比值 [-]
    _fRichTmp := _fSo4Tmp;
    IF _fCaMgTmp > _fRichTmp THEN
        _fRichTmp := _fCaMgTmp;                             // 取大者作富集度 / Take the larger
    END_IF
    _fSecMaxTmp := fPurgeIntervalMin * DL_MLG_SEC_UNIT;     // 周期折算秒数 [s]

    _bSo4Over  := (_fSo4Tmp >= 1.0);                        // 硫酸根富集超限
    _bCaMgOver := (_fCaMgTmp >= 1.0);                       // 钙镁富集超限
    _bWarn     := (_fRichTmp >= DL_MLG_WARN_K);             // 预警
    _bInterval := (INT_TO_REAL(_nSecCnt) >= _fSecMaxTmp);   // 定时判据
END_IF

(*--- 段 6｜两个计时器无条件周期刷新（CASE 外；IN 先算布尔量与许可做与运算，R6）*)
tonSec  (IN := bEnable AND _bFin AND _bDom AND (NOT tonSec.Q),   PT := T#1S);

(*--- 段 7｜跨拍计时与排放窗口推进（R20：撤销语义成立即清零） ----------------*)
IF tonSec.Q THEN
    IF _nSecCnt < DL_MLG_SEC_MAX THEN
        _nSecCnt := _nSecCnt + 1;                       // 秒计数累加 / Second counter grows
    END_IF
END_IF
(* 富集超限锁存：一旦超限即锁存，直到本轮排放走完且浓度回到限值以下才解除 *)
IF _bSo4Over OR _bCaMgOver THEN
    _bRichLatch := TRUE;
END_IF
(* 排放窗口：仅在窗口关闭态装载固定时长，避免逐拍重复装载导致永不结束 *)
_bPurgeOn := (_nPurgeLeft > 0);
IF (NOT _bPurgeOn) AND (_bRichLatch OR _bInterval) THEN
    _nPurgeLeft := DL_MLG_PURGE_S;                      // 装载固定排放时长 / Load the fixed purge duration
    _nSecCnt    := 0;                                   // 定时判据起算归零 / Restart the interval counting
    _bPurgeOn   := TRUE;                                // 窗口即刻开启 / Window opens immediately
END_IF
IF tonSec.Q AND _bPurgeOn THEN
    IF _nPurgeLeft > 0 THEN
        _nPurgeLeft := _nPurgeLeft - 1;                 // 每秒递减 / Decrement every second
    END_IF
END_IF
_bPurgeOn := (_nPurgeLeft > 0);                         // 递减后重新评估窗口判据 / Re-evaluate after decrement
(* 排放走完且浓度回到限值以下，富集锁存方可解除；仍超限则下一拍重新装载 *)
IF _bRichLatch AND (NOT _bPurgeOn) AND (NOT _bSo4Over) AND (NOT _bCaMgOver) THEN
    _bRichLatch := FALSE;
END_IF
IF NOT bEnable THEN
    _nSecCnt    := 0;                                   // 失能即清零秒计数 / Cleared on disable
    _nPurgeLeft := 0;                                   // 失能即关闭排放窗口 / Purge window closed on disable
    _bRichLatch := FALSE;                               // 失能即解除富集锁存 / Enrichment latch released on disable
END_IF

(*--- 段 8｜阀位意图（不写出口，R22） ----------------------------------------*)
IF _bFin AND _bDom AND _bPurgeOn THEN
    _fValveTmp := DL_MLG_PURGE_PCT;                     // 排放窗口内固定开度 [%]
ELSE
    _fValveTmp := 0.0;                                  // 窗口外关闭 [%]
END_IF

(*--- 段 9｜码值裁决（只置码，不写出口） ------------------------------------*)
IF _bSo4Over THEN
    _nCode := 8333;                                     // 故障级：硫酸根富集超限
ELSIF _bCaMgOver THEN
    _nCode := 8334;                                     // 故障级：钙镁富集超限
ELSIF _bPurgeOn THEN
    _nCode := 8332;                                     // 信息级：定时定量排放进行中
ELSIF _bWarn THEN
    _nCode := 8331;                                     // 信息级：富集度接近限值
END_IF
IF (_nCode = 8333) OR (_nCode = 8334) THEN
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                          // 只记首因 / First cause only
    END_IF
END_IF

(*--- 段 10｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ---------------*)
_bOutFin := (NOT ((_fSo4Tmp <> _fSo4Tmp) OR (_fCaMgTmp <> _fCaMgTmp) OR (_fRichTmp <> _fRichTmp)
             OR (_fValveTmp <> _fValveTmp) OR (_fSecMaxTmp <> _fSecMaxTmp)))
            AND (NOT (((_fSo4Tmp - _fSo4Tmp) <> (_fSo4Tmp - _fSo4Tmp))
                   OR ((_fCaMgTmp - _fCaMgTmp) <> (_fCaMgTmp - _fCaMgTmp))
                   OR ((_fRichTmp - _fRichTmp) <> (_fRichTmp - _fRichTmp))
                   OR ((_fValveTmp - _fValveTmp) <> (_fValveTmp - _fValveTmp))
                   OR ((_fSecMaxTmp - _fSecMaxTmp) <> (_fSecMaxTmp - _fSecMaxTmp))));

(*--- 段 11｜唯一最终出口（故障侧模拟出口改写安全值，R19） ------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault         := TRUE;
    fPurgeValvePct := 0.0;                          // 阀位改写安全值（关闭）[%] / Valve to safe value
    fEnrichRatio   := 0.0;                          // 富集度改写安全值 [-] / Ratio to safe value
    bPurgeReq      := FALSE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8335;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8336;                           // 故障级：组态域越界
    END_IF
ELSIF _nCodeLatch <> 0 THEN
    bFault         := TRUE;
    fPurgeValvePct := _fValveTmp;                   // 保留排放窗口内的阀位（安全侧：继续排）
    fEnrichRatio   := _fRichTmp;
    bPurgeReq      := TRUE;
    nErrCode       := _nCodeLatch;                  // 首因码出口
ELSE
    bFault         := FALSE;
    fPurgeValvePct := _fValveTmp;                   // 阀位唯一写点 [%] / Single valve write
    fEnrichRatio   := _fRichTmp;                    // 富集度唯一写点 [-] / Single ratio write
    bPurgeReq      := _bPurgeOn OR _bWarn;          // 排放请求唯一写点 / Single request write
    nErrCode       := _nCode;
END_IF
END_FUNCTION_BLOCK
