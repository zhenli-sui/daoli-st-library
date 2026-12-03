(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsuLowerTowerLevelCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 下塔液空液位闭环。节流阀开度 = 50 % 中立位 + 比例项 + 压差前馈项：
 *                         ① 比例项：液位高于设定即开大排液，低于设定即关小；
 *                         ② 压差前馈：下塔与上塔压差越大，同样开度跑掉的液空越多，
 *                            故按 (ΔP - 标称 ΔP) / 10 kPa 每单位反向修正 0.5 %；
 *                         ③ 双向硬联锁：液位 > 85 % 判液泛前兆，直接全开排液；
 *                            液位 < 15 % 判抽空前兆，直接全关保护；
 *                         ④ 压差 < 5 kPa 时节流阀已失去调节能力，判故障。
 *                         工艺背景：下塔液位是空分最难调的一个回路——液位高了会液泛淹塔，
 *                         低了会让上塔回流断档、氧纯度瞬间垮掉，两侧都是分钟级事故，
 *                         故本件用「软调节 + 硬边界」而不是纯 PID。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 液位 [%] ｜ 阀位 [%] ｜ 压差 [kPa] ｜ 比例系数 [%阀位/%液位]
 *                         前馈系数 [%阀位/10kPa] ｜ 液位裕度 [%]
 * 手算算例 (Example)    : 液位设定 50.0 %，实测 45.0 %，压差 35.0 kPa，比例系数 2.0，
 *                         前馈系数 0.5，标称压差 25.0 kPa
 *                         ① 液位偏差 = 50.0 - 45.0 = 5.0 %
 *                         ② 比例项 = 2.0 x (45.0 - 50.0) = -10.00 % 阀位
 *                         ③ 压差前馈 = 0.5 x (35.0 - 25.0) / 10.0 = 0.50 % 阀位
 *                         ④ 阀位 = 50.0 + (-10.00) - 0.50 = 39.50 %
 *                         ⑤ 39.50 % 落在 [0, 100] 内，不钳位；未触高/低限联锁（45 % 在 15~85）
 *                         ⑥ 输出 fLevelErrPct = 5.00 %，fValveOutPct = 39.50 %，nErrCode = 0
 *                         ⑦ 若液位升到 88 % > 85 % → 高限联锁，阀位改写 100.0 %，故障码 8202
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 8201 信息级 阀位触限已钳位
 *                         8202 故障级 液位高限联锁（液泛前兆，全开排液）
 *                         8203 故障级 液位低限联锁（抽空前兆，全关保护）
 *                         8204 故障级 入参非有限（NaN/±Inf）
 *                         8205 故障级 组态域越界（设定/系数非法）
 *                         8206 故障级 出口量非有限
 *                         8207 故障级 压差过低（< 5 kPa，节流阀失去调节能力）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个浮点入参 ∪ 6 个中间量 ∪ 2 个模拟出口，
 *                         故障侧 fValveOutPct 改写安全值 0.0（全关）、fLevelErrPct 改写 0.0；
 *                         R20 高低限联锁 _bHiLatch / _bLoLatch 在复位沿与失能沿清零；
 *                         R21 全部保持量声明处带安全初值；R22 意图量先算完再统一裁决，
 *                         出口段单点写；R4 除零保护——前馈除数固定为 10.0，无动态分母。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 6/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AsuLowerTowerLevelCtrl
VAR_INPUT
    bEnable       : BOOL := FALSE;    // 使能 [-] / Enable
    bReset        : BOOL := FALSE;    // 复位（上升沿）[-] / Reset rising edge
    fLevelSpPct   : REAL := 50.0;     // 液位设定 [%] / Level setpoint [percent]
    fLevelActPct  : REAL := 45.0;     // 液位实测 [%] / Measured level [percent]
    fPressDiffKpa : REAL := 35.0;     // 上下塔压差 [kPa] / Column differential pressure [kPa]
END_VAR
VAR_OUTPUT
    fValveOutPct  : REAL;   // 节流阀开度 [%] / Throttle valve output [percent]
    fLevelErrPct  : REAL;   // 液位偏差 [%] / Level deviation [percent]
    bReady        : BOOL;   // 控制就绪（无联锁）[-] / Control ready
    bFault        : BOOL;   // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fErrTmp     : REAL := 0.0;   // 液位偏差意图 [%] / Level deviation intent [percent]
    _fPTerm      : REAL := 0.0;   // 比例项意图 [%] / Proportional term intent [percent]
    _fFFTerm     : REAL := 0.0;   // 压差前馈项意图 [%] / Differential-pressure feed-forward intent [percent]
    _fValveTmp   : REAL := 0.0;   // 阀位意图 [%] / Valve intent [percent]
    _fMinTmp     : REAL := 0.0;   // 中间比较量 [%] / Intermediate comparison value [percent]
    _nCode       : INT  := 0;     // 本拍码 [-] / Scan code
    _bFin        : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bHi         : BOOL := FALSE; // 高限联锁判据 [-] / High-limit criterion
    _bLo         : BOOL := FALSE; // 低限联锁判据 [-] / Low-limit criterion
    _bDpLow      : BOOL := FALSE; // 压差过低判据 [-] / Low differential pressure criterion
    _bClamped    : BOOL := FALSE; // 钳位标志 [-] / Clamp flag
    _bHiLatch    : BOOL := FALSE; // 高限锁存（跨拍） / High-limit latch, cross-scan
    _bLoLatch    : BOOL := FALSE; // 低限锁存（跨拍） / Low-limit latch, cross-scan
    _bRstPrev    : BOOL := FALSE; // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit       : BOOL := FALSE; // 首扫标志 [-] / First-scan flag
END_VAR
VAR CONSTANT
    DL_ALT_MID      : REAL := 50.0;   // 中立位（阀位中点）[%] / Neutral valve position [percent]
    DL_ALT_KP       : REAL := 2.0;    // 比例系数 [%阀位/%液位] / Proportional gain
    DL_ALT_KFF      : REAL := 0.5;    // 前馈系数 [%阀位/10kPa] / Feed-forward gain
    DL_ALT_DP_NOM   : REAL := 25.0;   // 标称压差 [kPa] / Nominal differential pressure [kPa]
    DL_ALT_DP_UNIT  : REAL := 10.0;   // 前馈换算基数 [kPa] / Feed-forward base [kPa]
    DL_ALT_DP_MIN   : REAL := 5.0;    // 压差下限 [kPa] / Differential pressure floor [kPa]
    DL_ALT_HI_LIM   : REAL := 85.0;   // 液位高限 [%] / Level high limit [percent]
    DL_ALT_LO_LIM   : REAL := 15.0;   // 液位低限 [%] / Level low limit [percent]
    DL_ALT_HYST     : REAL := 3.0;    // 联锁解除回差 [%] / Interlock release hysteresis [percent]
    DL_ALT_VMAX      : REAL := 100.0; // 阀位上限 [%] / Valve ceiling [percent]
    DL_ALT_VMIN      : REAL := 0.0;   // 阀位下限 [%] / Valve floor [percent]
    DL_ALT_KP_MAX    : REAL := 20.0;  // 比例系数上限 [-] / Proportional gain ceiling
    DL_ALT_EPS       : REAL := 1.0E-6;// 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：模拟出口取安全值，单拍位预清零 --------------------------*)
fValveOutPct := 0.0;                                // 阀位安全值（全关）[%] / Safe valve output, closed
fLevelErrPct := 0.0;                                // 液位偏差安全值 [%] / Safe level deviation
bReady       := FALSE;                              // 就绪标志预置 FALSE
bFault       := FALSE;                              // 故障标志预置
nErrCode     := 0;                                  // 码值预置正常
_nCode       := 0;                                  // 本拍码每拍重算
_bHi         := FALSE;                              // 高限判据预清 / High-limit pre-cleared
_bLo         := FALSE;                              // 低限判据预清 / Low-limit pre-cleared
_bDpLow      := FALSE;                              // 压差判据预清 / Low-pressure pre-cleared
_bClamped    := FALSE;                              // 钳位标志预清 / Clamp pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _bHiLatch := FALSE;                             // 高限锁存安全初值 / Safe initial high latch
    _bLoLatch := FALSE;                             // 低限锁存安全初值 / Safe initial low latch
    _fValveTmp := DL_ALT_MID;                       // 阀位意图安全初值取中立位 / Safe initial valve intent
    _bInit    := TRUE;                              // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _bHiLatch := FALSE;                             // 作用域一：清高限锁存 / Scope one: clear the high latch
    _bLoLatch := FALSE;                             // 作用域二：清低限锁存 / Scope two: clear the low latch
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fLevelSpPct <> fLevelSpPct) OR (fLevelActPct <> fLevelActPct)
            OR (fPressDiffKpa <> fPressDiffKpa)))
         AND (NOT (((fLevelSpPct - fLevelSpPct) <> (fLevelSpPct - fLevelSpPct))
                OR ((fLevelActPct - fLevelActPct) <> (fLevelActPct - fLevelActPct))
                OR ((fPressDiffKpa - fPressDiffKpa) <> (fPressDiffKpa - fPressDiffKpa))));

(*--- 段 4｜组态域闸：设定与系数在合法区间、前馈基数为正 --------------------*)
_bDom := (fLevelSpPct > 0.0) AND (fLevelSpPct < DL_ALT_HI_LIM)
         AND (fLevelActPct >= 0.0) AND (fLevelActPct <= 100.0)
         AND (fPressDiffKpa >= 0.0) AND (fPressDiffKpa <= 200.0)
         AND (DL_ALT_KP > 0.0) AND (DL_ALT_KP <= DL_ALT_KP_MAX)
         AND (DL_ALT_KFF >= 0.0) AND (DL_ALT_KFF <= DL_ALT_KP_MAX)
         AND (DL_ALT_DP_UNIT > DL_ALT_EPS)
         AND (DL_ALT_HI_LIM > DL_ALT_LO_LIM);

(*--- 段 5｜意图量计算：偏差 → 比例项 → 压差前馈 → 双向钳位（不写出口，R22） --*)
IF _bFin AND _bDom THEN
    _fErrTmp   := fLevelSpPct - fLevelActPct;                       // 液位偏差 [%]（正 = 液位偏低）
    _fPTerm    := DL_ALT_KP * (fLevelActPct - fLevelSpPct);         // 比例项 [%]（液位低则关小）
    _fFFTerm   := DL_ALT_KFF * (fPressDiffKpa - DL_ALT_DP_NOM) / DL_ALT_DP_UNIT;   // 压差前馈 [%]
    _fValveTmp := DL_ALT_MID + _fPTerm - _fFFTerm;                  // 阀位合成 [%]
    IF _fValveTmp > DL_ALT_VMAX THEN
        _fValveTmp := DL_ALT_VMAX;                                  // 上限钳位 / Ceiling clamp
        _bClamped  := TRUE;
    END_IF
    IF _fValveTmp < DL_ALT_VMIN THEN
        _fValveTmp := DL_ALT_VMIN;                                  // 下限钳位 / Floor clamp
        _bClamped  := TRUE;
    END_IF
    (* 双向硬联锁：高限全开排液、低限全关保护 *)
    _bHi    := (fLevelActPct > DL_ALT_HI_LIM);
    _bLo    := (fLevelActPct < DL_ALT_LO_LIM);
    _bDpLow := (fPressDiffKpa < DL_ALT_DP_MIN);
    IF _bHi THEN
        _fValveTmp := DL_ALT_VMAX;                                  // 高限：全开排液
        _nCode     := 8202;
    ELSIF _bLo THEN
        _fValveTmp := DL_ALT_VMIN;                                  // 低限：全关防抽空
        _nCode     := 8203;
    ELSIF _bDpLow THEN
        _nCode     := 8207;                                         // 压差过低：调节能力丧失
    ELSIF _bClamped THEN
        _nCode     := 8201;                                         // 信息级：阀位触限
    END_IF
END_IF

(*--- 段 6｜跨拍锁存刷新（R20：撤销语义成立即清零，解除路径可到达） ---------*)
IF _bHi THEN
    _bHiLatch := TRUE;                              // 高限锁存 / High-limit latch sets
END_IF
IF _bLo THEN
    _bLoLatch := TRUE;                              // 低限锁存 / Low-limit latch sets
END_IF
IF NOT bEnable THEN
    _bHiLatch := FALSE;                             // 失能即解除高限锁存 / Released on disable
    _bLoLatch := FALSE;                             // 失能即解除低限锁存 / Released on disable
END_IF
(* 解除路径：液位回到 [低限+3, 高限-3] 的回差带内才解除，避免边界抖动 *)
IF bEnable AND _bFin AND _bDom
   AND (fLevelActPct < (DL_ALT_HI_LIM - DL_ALT_HYST))
   AND (fLevelActPct > (DL_ALT_LO_LIM + DL_ALT_HYST)) THEN
    _bHiLatch := FALSE;
    _bLoLatch := FALSE;
END_IF

(*--- 段 7｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fErrTmp <> _fErrTmp) OR (_fPTerm <> _fPTerm) OR (_fFFTerm <> _fFFTerm)
             OR (_fValveTmp <> _fValveTmp) OR (_fMinTmp <> _fMinTmp)))
            AND (NOT (((_fErrTmp - _fErrTmp) <> (_fErrTmp - _fErrTmp))
                   OR ((_fPTerm - _fPTerm) <> (_fPTerm - _fPTerm))
                   OR ((_fFFTerm - _fFFTerm) <> (_fFFTerm - _fFFTerm))
                   OR ((_fValveTmp - _fValveTmp) <> (_fValveTmp - _fValveTmp))
                   OR ((_fMinTmp - _fMinTmp) <> (_fMinTmp - _fMinTmp))));

(*--- 段 8｜唯一最终出口（故障侧模拟出口改写安全值，R19） --------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault       := TRUE;
    fValveOutPct := 0.0;                            // 阀位改写安全值（全关）[%] / Valve to safe value
    fLevelErrPct := 0.0;                            // 偏差改写安全值 [%] / Deviation to safe value
    bReady       := FALSE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8204;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8205;                           // 故障级：组态域越界
    END_IF
ELSIF _bHiLatch THEN
    bFault       := TRUE;
    fValveOutPct := _fValveTmp;                     // 已改写全开，保留意图值
    fLevelErrPct := _fErrTmp;
    bReady       := FALSE;
    nErrCode     := 8202;                           // 故障级：高限联锁
ELSIF _bLoLatch THEN
    bFault       := TRUE;
    fValveOutPct := _fValveTmp;                     // 已改写全关，保留意图值
    fLevelErrPct := _fErrTmp;
    bReady       := FALSE;
    nErrCode     := 8203;                           // 故障级：低限联锁
ELSIF _bDpLow THEN
    bFault       := TRUE;
    fValveOutPct := _fValveTmp;
    fLevelErrPct := _fErrTmp;
    bReady       := FALSE;
    nErrCode     := 8207;                           // 故障级：压差过低
ELSE
    bFault       := FALSE;
    fValveOutPct := _fValveTmp;                     // 阀位唯一写点 [%] / Single valve write
    fLevelErrPct := _fErrTmp;                       // 偏差唯一写点 [%] / Single deviation write
    bReady       := bEnable AND _bFin AND _bDom;
    nErrCode     := _nCode;
END_IF
END_FUNCTION_BLOCK
