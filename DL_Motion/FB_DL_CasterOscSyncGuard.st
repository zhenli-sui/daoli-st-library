(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CasterOscSyncGuard
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 振动-拉速同步偏差守护。按拉速实测值反解应到的振频，与振频
 *                         实测值比较得同步偏差，偏差越限并持续超过 tHoldS 即判跳闸，
 *                         输出把拉速给定压到「与实测振频匹配的拉速」，跨拍锁存待复位。
 *                         工艺背景：结晶器振频由拉速按经验比例给定，一旦振频跟丢或拉速
 *                         单飞，负滑脱时间会瞬间掉到零，坯壳粘结漏钢。因此守护必须
 *                         先降速对齐、再等人工复位，不能自愈放开。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；振频-拉速比例由常量 DL_OSG_KF 承担
 * 单位 (Units)          : 拉速 [m/min] ｜ 振频 [次/分 cpm] ｜ 同步偏差 [%]
 *                         偏差限 [%] ｜ 保持时间 [s] ｜ 比例系数 [cpm/(m/min)]
 * 手算算例 (Example)    : 拉速给定 1.30 m/min，拉速实测 1.30 m/min，振频实测 112.0 cpm
 *                         偏差限 8.0 %，保持时间 2 s，比例系数 100 cpm/(m/min)
 *                         ① 应到振频 = 100 x 1.30 = 130.0 cpm
 *                         ② 同步偏差 = |112.0-130.0|/130.0 x 100 = 18.0/130.0 x 100
 *                            = 13.846154 %
 *                         ③ 13.846154 % > 8.0 % → 计时许可成立
 *                         ④ 连续保持 2 s（20 个 0.1 s 任务拍）→ tonHold.Q 置位 → 跳闸
 *                         ⑤ 匹配拉速 = 112.0/100 = 1.12 m/min
 *                         ⑥ 拉速出口 = MIN(1.30, 1.12) = 1.12 m/min（降速对齐，非停车）
 *                         ⑦ 复位后 _bTripped 清零，出口回到 1.30 m/min
 * 错误码表 (Codes)      : 7751 信息级 同步偏差进入保持计时窗（未跳闸）
 *                         7752 故障级 同步偏差超限且保持到期，已跳闸
 *                         7753 故障级 入参非有限（NaN/±Inf）
 *                         7754 故障级 组态域越界（比例/限值/时限非正）
 *                         7755 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，跳闸侧
 *                         两个模拟出口改写安全值；R20 跳闸锁存 _bTripped 与 _rDevMax
 *                         在复位沿与失能沿双路径清零并回安全初值；R21 保持量带初值；
 *                         R22 意图量先算后统一过闸再单点写出口；R6 TON 的 IN 先算
 *                         布尔量 tsbHoldIn，且与「拉速实测本应存在」许可做与运算；
 *                         R23 头注 7 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 6/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_CasterOscSyncGuard
VAR_INPUT
    bEnable       : BOOL  := FALSE;   // 使能 [-] / Enable
    bReset        : BOOL  := FALSE;   // 复位（上升沿），清跳闸锁存 [-] / Reset rising edge, clears the trip latch
    fCastSpeedSp  : REAL  := 1.30;    // 拉速给定 [m/min] / Casting speed setpoint [m per min]
    fCastSpeedAct : REAL  := 1.30;    // 拉速实测 [m/min] / Casting speed measured [m per min]
    fOscFreqAct   : REAL  := 112.0;   // 振频实测 [次/分 cpm] / Oscillation frequency measured [cpm]
    fSyncLimPct   : REAL  := 8.0;     // 同步偏差限 [%] / Synchronisation deviation limit [percent]
    tHoldS        : TIME  := T#2S;    // 偏差保持定时 [s]，到期即跳闸 / Deviation hold time, trip on expiry
END_VAR
VAR_OUTPUT
    fCastSpeedOut : REAL;   // 拉速给定出口 [m/min] / Casting speed setpoint outlet [m per min]
    fSyncDevPct   : REAL;   // 同步偏差 [%] / Synchronisation deviation [percent]
    bTripped      : BOOL;   // 跳闸锁存 [-] / Trip latch
    bFault        : BOOL;   // 故障标志 [-] / Fault flag
    nErrCode      : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fFreqExp    : REAL := 0.0;    // 应到振频 [cpm] / Expected oscillation frequency [cpm]
    _fDevTmp     : REAL := 0.0;    // 同步偏差意图量 [%] / Synchronisation deviation intent [percent]
    _fSpeedMatch : REAL := 0.0;    // 与实测振频匹配的拉速 [m/min] / Speed matching the measured frequency
    _fSpeedTmp   : REAL := 0.0;    // 拉速出口意图量 [m/min] / Speed outlet intent [m per min]
    _fDevPeak    : REAL := 0.0;    // 跳闸时刻偏差峰值保持量 [%] / Held peak deviation at trip [percent]
    _nCode       : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin        : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bDevOver    : BOOL := FALSE;  // 偏差越限单拍标志 [-] / Deviation-over-limit flag
    _bHoldPermit : BOOL := FALSE;  // 保持计时许可 [-] / Hold timer permission
    _bHoldIn     : BOOL := FALSE;  // 保持计时器 IN 派生量 [-] / Derived IN of the hold timer
    _bTripLatch  : BOOL := FALSE;  // 跳闸锁存位 [-] / Trip latch
    _bRstPrev    : BOOL := FALSE;  // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit       : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
    tonHold      : TON;            // 偏差保持定时器 [s] / Deviation hold timer [s]
END_VAR
VAR CONSTANT
    DL_OSG_KF    : REAL := 100.0;   // 振频-拉速比例 [cpm/(m/min)] / Frequency-to-speed ratio
    DL_OSG_LIM_MX: REAL := 50.0;    // 偏差限上限 [%] / Deviation limit ceiling [percent]
    DL_OSG_SP_MX : REAL := 8.0;     // 拉速给定上限 [m/min] / Speed setpoint ceiling [m per min]
    DL_OSG_EPS   : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
    DL_OSG_PCT   : REAL := 100.0;   // 百分数换算 [-] / Percent conversion
END_VAR

(*--- 段 1｜单拍位预清零（保持量不入此清单，R107） ----------------------------*)
_bDevOver    := FALSE;                              // 偏差越限标志预清 / Deviation flag pre-cleared
_bHoldPermit := FALSE;                              // 计时许可预清 / Timer permission pre-cleared
_nCode       := 0;                                  // 内部码每拍重算 / Code recomputed every scan

(*--- 段 2｜首扫与复位沿：跳闸锁存与峰值保持量清零回安全初值（R20/R21） --------*)
IF NOT _bInit THEN
    _bTripLatch := FALSE;                           // 跳闸锁存安全初值 / Safe initial trip latch
    _fDevPeak   := 0.0;                             // 峰值保持量安全初值 / Safe initial peak deviation
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _bTripLatch := FALSE;                           // 作用域一：清跳闸锁存 / Scope one: clear the trip latch
    _fDevPeak   := 0.0;                             // 作用域二：清偏差峰值保持量 / Scope two: clear the peak deviation
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fCastSpeedSp <> fCastSpeedSp) OR (fCastSpeedAct <> fCastSpeedAct)
            OR (fOscFreqAct <> fOscFreqAct) OR (fSyncLimPct <> fSyncLimPct)))
         AND (NOT (((fCastSpeedSp - fCastSpeedSp) <> (fCastSpeedSp - fCastSpeedSp))
                OR ((fCastSpeedAct - fCastSpeedAct) <> (fCastSpeedAct - fCastSpeedAct))
                OR ((fOscFreqAct - fOscFreqAct) <> (fOscFreqAct - fOscFreqAct))
                OR ((fSyncLimPct - fSyncLimPct) <> (fSyncLimPct - fSyncLimPct))));

(*--- 段 4｜组态域闸：限值在域、时限非零、拉速给定非负 ------------------------*)
_bDom := (fSyncLimPct > DL_OSG_EPS) AND (fSyncLimPct <= DL_OSG_LIM_MX)
         AND (fCastSpeedSp >= 0.0) AND (fCastSpeedSp <= DL_OSG_SP_MX)
         AND (tHoldS > T#0S) AND (tHoldS <= T#60S);

(*--- 段 5｜意图量计算：应到振频、偏差、匹配拉速（不写出口，R22） -------------*)
IF _bFin AND _bDom THEN
    _fFreqExp := DL_OSG_KF * fCastSpeedAct;         // 应到振频 [cpm] / Expected frequency [cpm]
    IF _fFreqExp > DL_OSG_EPS THEN
        _fDevTmp := ABS(fOscFreqAct - _fFreqExp) / _fFreqExp * DL_OSG_PCT;   // 同步偏差 [%]
        IF fOscFreqAct > DL_OSG_EPS THEN
            _fSpeedMatch := fOscFreqAct / DL_OSG_KF;   // 与实测振频匹配的拉速 [m/min]
        ELSE
            _fSpeedMatch := 0.0;                       // 振频为零则匹配拉速为零（安全侧）
        END_IF
        _bDevOver := (_fDevTmp > fSyncLimPct);      // 偏差越限判据 / Deviation over-limit criterion
        _fSpeedTmp := fCastSpeedSp;                 // 跳闸后拉速意图量初值 [m/min] / Speed intent, initialised to the setpoint
        IF _fSpeedMatch < _fSpeedTmp THEN
            _fSpeedTmp := _fSpeedMatch;             // 降速对齐：取给定与匹配拉速的较小者 [m/min] / Align to the smaller one
        END_IF
        IF _bDevOver THEN
            _nCode := 7751;                         // 信息级：进入保持计时窗 / Info: hold window entered
        END_IF
    END_IF
END_IF

(*--- 段 6｜保持计时器无条件周期刷新（CASE 外，R7）；IN = 偏差越限 AND 许可 ------*)
(* 许可含三与项：使能、拉速实测本应存在（>0）、当前无硬故障；缺一项即不计时 *)
_bHoldPermit := bEnable AND (_fFreqExp > DL_OSG_EPS) AND _bFin AND _bDom AND (NOT _bTripLatch);
_bHoldIn     := _bDevOver AND _bHoldPermit;         // 先算布尔量，禁止把 TON 调用写进 IF 条件
tonHold(IN := _bHoldIn, PT := tHoldS);              // 偏差保持定时器 / Deviation hold timer

(*--- 段 7｜跳闸锁存（计时到期置锁存，并记录偏差峰值） ------------------------*)
IF tonHold.Q AND (NOT _bTripLatch) THEN
    _bTripLatch := TRUE;                            // 跳闸锁存置位 / Trip latch set
    _fDevPeak   := _fDevTmp;                        // 记录跳闸时刻偏差峰值 [%] / Record the peak deviation at trip
    _nCode      := 7752;                            // 故障级：偏差超限已跳闸 / Fault: tripped on deviation
END_IF
IF (NOT bEnable) AND (NOT _bDevOver) THEN
    _bTripLatch := FALSE;                           // 解除路径：失能且偏差已消失（可到达） / Release path reachable
    _fDevPeak   := 0.0;                             // 峰值保持量同步清零 / Peak cleared together
END_IF

(*--- 段 8｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fFreqExp <> _fFreqExp) OR (_fDevTmp <> _fDevTmp)
             OR (_fSpeedMatch <> _fSpeedMatch) OR (_fSpeedTmp <> _fSpeedTmp)
             OR (_fDevPeak <> _fDevPeak)))
            AND (NOT (((_fFreqExp - _fFreqExp) <> (_fFreqExp - _fFreqExp))
                   OR ((_fDevTmp - _fDevTmp) <> (_fDevTmp - _fDevTmp))
                   OR ((_fSpeedMatch - _fSpeedMatch) <> (_fSpeedMatch - _fSpeedMatch))
                   OR ((_fSpeedTmp - _fSpeedTmp) <> (_fSpeedTmp - _fSpeedTmp))
                   OR ((_fDevPeak - _fDevPeak) <> (_fDevPeak - _fDevPeak))));

(*--- 段 9｜唯一最终出口（故障/跳闸侧拉速给定改写安全值，R19） ----------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault        := TRUE;                          // 硬故障 / Hard fault
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 7753;                           // 故障级：入参或出口非有限 / Fault: non-finite input or outlet
    ELSE
        nErrCode := 7754;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    fCastSpeedOut := 0.0;                           // 拉速给定改写安全值（停止给定）[m/min] / Speed rewritten to safe value
    fSyncDevPct   := 0.0;                           // 偏差改写安全值 [%] / Deviation rewritten to safe value
    bTripped      := _bTripLatch;
ELSIF _bTripLatch THEN
    bFault        := TRUE;
    nErrCode      := 7752;                          // 故障级：偏差超限已跳闸（锁存回放） / Fault: latched trip
    fCastSpeedOut := _fSpeedTmp;                    // 拉速给定唯一写点（跳闸分支，意图量已在段 5 过闸）
    fSyncDevPct   := _fDevPeak;                     // 偏差出口回放峰值（不随当下输入漂移） / Deviation replays the held peak
    bTripped      := TRUE;
ELSE
    bFault        := FALSE;
    nErrCode      := _nCode;
    fCastSpeedOut := fCastSpeedSp;                  // 拉速给定唯一写点（正常分支），原样放行 / Single write, pass-through
    fSyncDevPct   := _fDevTmp;                      // 偏差出口 / Deviation outlet
    bTripped      := FALSE;
END_IF
END_FUNCTION_BLOCK
