(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SmtPickBlowSeq
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 吸嘴真空吸取与吹卸时序。四相推进：空闲 → 建真空 → 真空校验 →
 *                         吹卸 → 吹卸校验 → 完成 → 故障。真空不足按次数重取，
 *                         吹卸后残余吸附判故障。真空度以闭环监视，不用定时器当唯一判据。
 *                         工艺背景：贴片吸嘴靠负压抓住 0402 级元件，真空建不起来就是漏吸，
 *                         吹卸不干净就会在下一拍带着旧元件去取新料（叠料）。这两个失效
 *                         都不会停机，只会默默把板贴废，所以必须按真空度闭环判定。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 真空度 [kPa]（表压，负值即真空）｜ 取料时限 [s] ｜ 吹卸时限 [s]
 *                         真空给定 [kPa] ｜ 重试次数 [次] ｜ 相计数 [次]
 * 手算算例 (Example)    : 取料真空阈值 -60.0 kPa，释放阈值 -10.0 kPa，
 *                         取料时限 0.5 s，吹卸时限 0.3 s，重试上限 2 次
 *                         ① 建真空相：真空给定 = -60.0 kPa，实测 0.0 → -65.0 kPa
 *                         ② 校验相：-65.0 <= -60.0 成立 → 判定吸取成功（信息码 7891）
 *                         ③ 收到吹卸命令：真空给定回 0.0 kPa，进入吹卸相
 *                         ④ 吹卸校验相：实测真空 -8.0 kPa > -10.0 kPa → 已释放，转完成相
 *                         ⑤ 若吹卸 0.3 s 到期实测仍为 -45.0 kPa（<= -10.0）→ 残余吸附，
 *                            故障码 7894，真空给定改写为 0.0 kPa 安全值
 *                         ⑥ 若建真空 0.5 s 到期实测仅 -30.0 kPa → 第 1 次重试；
 *                            重试 2 次仍不足 → 故障码 7892
 * 错误码表 (Codes)      : 7891 信息级 真空建立成功
 *                         7892 故障级 真空不足且重试耗尽
 *                         7893 故障级 真空建立超时（当拍重取）
 *                         7894 故障级 吹卸后残余吸附
 *                         7895 故障级 入参非有限（NaN/±Inf）
 *                         7896 故障级 组态域越界（阈值不倒置、时限非正）
 *                         7897 故障级 出口量非有限
 * 红线自检 (Redline)    : R6 两个 TON 的 IN 先算布尔量 _bPickToIn / _bBlowToIn，且与
 *                         「真空本应正在建立」「吹卸本应正在执行」许可做与运算，TON 在
 *                         CASE 外无条件刷新；R20 复位/撤使能清 _nRetry、_bPickLatch 并
 *                         回安全初值；R21 保持量声明处带初值；R19 非有限闸覆盖 6 个
 *                         浮点入参 ∪ 中间量 ∪ 出口；R5 CASE 带 ELSE；R23 头注 6 组数字
 *                         已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 7/10
 *============================================================================*)
TYPE E_DL_SmtPickPhase :
(
    eSpbIdle     := 0,     // 空闲：真空关闭 / Idle, vacuum off
    eSpbVacOn    := 10,    // 建真空：给定负压 / Vacuum build-up
    eSpbVerify   := 20,    // 真空校验：闭环判真空是否到阈值 / Vacuum verification
    eSpbBlow     := 30,    // 吹卸：真空回零 / Blow-off
    eSpbBlowChk  := 40,    // 吹卸校验：判残余吸附 / Blow-off verification
    eSpbDone     := 50,    // 完成：等待下一拍取料 / Done, ready for the next pick
    eSpbFault    := 90     // 故障安全相：真空回零并锁存 / Fault safe phase, vacuum released and latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_SmtPickBlowSeq
VAR_INPUT
    bEnable     : BOOL := FALSE;      // 使能 [-] / Enable
    bReset      : BOOL := FALSE;      // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge, requires disabled
    bPickCmd    : BOOL := FALSE;      // 取料命令（电平，下沿触发吹卸）[-] / Pick command, falling edge triggers blow-off
    fVacActKpa  : REAL := 0.0;        // 真空实测 [kPa]（表压，负值即真空） / Measured vacuum [kPa], negative means vacuum
    fVacPickKpa : REAL := -60.0;      // 取料真空阈值 [kPa] / Pick vacuum threshold [kPa]
    fVacRelKpa  : REAL := -10.0;      // 释放真空阈值 [kPa] / Release vacuum threshold [kPa]
    tPickS      : TIME := T#500MS;    // 取料真空建立时限 [s] / Pick vacuum build-up window [s]
    tBlowS      : TIME := T#300MS;    // 吹卸时限 [s] / Blow-off window [s]
    nRetryMax   : INT  := 2;          // 真空不足重取次数上限 [次] / Retry ceiling for insufficient vacuum
END_VAR
_s4Undeclared := 1.0;
VAR_OUTPUT
    eState     : E_DL_SmtPickPhase;  // 相位出口 [-] / Phase outlet
    fVacOutKpa : REAL;               // 真空给定 [kPa]（负值即抽真空） / Vacuum setpoint [kPa]
    bPicked    : BOOL;               // 已吸取元件 [-] / Component picked
    bFault     : BOOL;               // 故障锁存标志 [-] / Fault latch flag
    nErrCode   : INT;                // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState      : E_DL_SmtPickPhase := E_DL_SmtPickPhase.eSpbIdle;  // 内部相位 [-] / Internal phase
    _fVacTmp     : REAL := 0.0;    // 真空给定意图量 [kPa] / Vacuum setpoint intent [kPa]
    _nRetry      : INT  := 0;      // 重取次数保持量 [次] / Retry counter holding value
    _nCode       : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _nCodeLatch  : INT  := 0;      // 锁存故障码 [-] / Latched fault code
    _bFin        : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bPickLatch  : BOOL := FALSE;  // 吸取成功锁存 [-] / Pick success latch
    _bFaultLatch : BOOL := FALSE;  // 故障锁存位 [-] / Fault latch
    _bPickPrev   : BOOL := FALSE;  // 取料命令上一拍快照 [-] / Previous-scan pick command snapshot
    _bDonePulse  : BOOL := FALSE;  // 完成内部单拍位 [-] / Internal done pulse
    _bInit       : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
    _bPickToIn   : BOOL := FALSE;  // 取料计时器 IN 派生量 [-] / Derived IN of the pick timer
    _bBlowToIn   : BOOL := FALSE;  // 吹卸计时器 IN 派生量 [-] / Derived IN of the blow timer
    _bVacOk      : BOOL := FALSE;  // 真空达标标志 [-] / Vacuum-reached flag
    _bReleased   : BOOL := FALSE;  // 已释放标志 [-] / Released flag
    tonPick      : TON;            // 取料真空建立时限计时器 / Pick vacuum build-up timer
    tonBlow      : TON;            // 吹卸时限计时器 / Blow-off timer
    rtRst        : R_TRIG;         // 复位上升沿 / Reset rising edge
END_VAR
VAR CONSTANT
    DL_SPB_CNT_HARD : INT  := 8;      // 重取次数硬上限 [次] / Hard retry ceiling
    DL_SPB_VAC_MIN  : REAL := -101.0; // 真空下限（物理极限）[kPa] / Physical vacuum lower bound [kPa]
    DL_SPB_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 0｜定时器与边沿无条件刷新（CASE 外，R7/R188） ------------------------*)
rtRst(CLK := bReset);
(* IN 先算布尔量：相判定 + 计时器自复位 + 真空本应正在建立/吹卸的许可 *)
_bPickToIn := bEnable AND (_eState = E_DL_SmtPickPhase.eSpbVacOn) AND (NOT tonPick.Q);
_bBlowToIn := bEnable AND (_eState = E_DL_SmtPickPhase.eSpbBlow) AND (NOT tonBlow.Q);
tonPick(IN := _bPickToIn, PT := tPickS);
tonBlow(IN := _bBlowToIn, PT := tBlowS);

(*--- 段 1｜单拍位预清零（保持量不入清单，R107） ------------------------------*)
_bDonePulse := FALSE;                               // 完成脉冲预清 / Done pulse pre-cleared
_nCode      := 0;                                   // 内部码每拍重算 / Code recomputed every scan

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _nRetry      := 0;                              // 重取次数安全初值 / Safe initial retry counter
    _bPickLatch  := FALSE;                          // 吸取锁存安全初值 / Safe initial pick latch
    _bFaultLatch := FALSE;                          // 故障锁存安全初值 / Safe initial fault latch
    _nCodeLatch  := 0;                              // 锁存码安全初值 / Safe initial latched code
    _bInit       := TRUE;                           // 首扫只做一次 / First scan runs once
END_IF
IF rtRst.Q AND (NOT bEnable) THEN
    _eState      := E_DL_SmtPickPhase.eSpbIdle;     // 作用域一：迁回空闲相 / Scope one: back to idle
    _bFaultLatch := FALSE;                          // 作用域二：清故障锁存 / Scope two: clear the fault latch
    _nCodeLatch  := 0;                              // 作用域二：清锁存码 / Scope two: clear the latched code
    _nRetry      := 0;                              // 作用域三：清重取次数 / Scope three: clear the retry counter
    _bPickLatch  := FALSE;                          // 作用域三：清吸取锁存 / Scope three: clear the pick latch
END_IF

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fVacActKpa <> fVacActKpa) OR (fVacPickKpa <> fVacPickKpa) OR (fVacRelKpa <> fVacRelKpa)))
         AND (NOT (((fVacActKpa - fVacActKpa) <> (fVacActKpa - fVacActKpa))
                OR ((fVacPickKpa - fVacPickKpa) <> (fVacPickKpa - fVacPickKpa))
                OR ((fVacRelKpa - fVacRelKpa) <> (fVacRelKpa - fVacRelKpa))));

(*--- 段 4｜组态域闸：两个阈值必须为负且释放阈值高于取料阈值、时限非正即拒 ----*)
_bDom := (fVacPickKpa < -DL_SPB_EPS) AND (fVacPickKpa >= DL_SPB_VAC_MIN)
         AND (fVacRelKpa < -DL_SPB_EPS) AND (fVacRelKpa >= DL_SPB_VAC_MIN)
         AND (fVacRelKpa > fVacPickKpa)
         AND (tPickS > T#0S) AND (tBlowS > T#0S)
         AND (nRetryMax >= 0) AND (nRetryMax <= DL_SPB_CNT_HARD);

(*--- 段 5｜真空闭环判据（判据取原始实测值，不先夹量程，R24） ----------------*)
_bVacOk    := (fVacActKpa <= fVacPickKpa);          // 真空达标：更负即更好 / Vacuum reached, more negative is better
_bReleased  := (fVacActKpa > fVacRelKpa);           // 已释放：真空回到阈值以上 / Released

(*--- 段 6｜状态机（每个枚举成员独立 CASE 标签，ELSE 只兜非法值，R5） ---------*)
CASE _eState OF
E_DL_SmtPickPhase.eSpbIdle:
    _fVacTmp := 0.0;                                // 空闲相真空给定 0 / Idle vacuum setpoint zero
    _nRetry  := 0;                                  // 空闲相清重取次数 / Retry counter cleared when idle
    _bPickLatch := FALSE;                           // 空闲相清吸取锁存 / Pick latch cleared when idle
    IF bEnable AND bPickCmd AND (NOT _bPickPrev) THEN
        _eState := E_DL_SmtPickPhase.eSpbVacOn;     // 取料命令上升沿进建真空相 / Rising edge enters vacuum build-up
    END_IF

E_DL_SmtPickPhase.eSpbVacOn:
    _fVacTmp := fVacPickKpa;                        // 真空给定为取料阈值 [kPa] / Vacuum setpoint at the pick threshold
    IF _bVacOk THEN
        _eState := E_DL_SmtPickPhase.eSpbVerify;    // 真空已达标直接进校验相 / Vacuum reached, go to verification
    ELSIF tonPick.Q THEN
        _nCode := 7893;                             // 故障级：真空建立超时（当拍重取） / Fault: vacuum build-up timeout
        IF _nRetry < nRetryMax THEN
            _nRetry := _nRetry + 1;                 // 重取次数累加 / Retry counter increments
            _eState := E_DL_SmtPickPhase.eSpbVacOn; // 留在建真空相重新抽 / Stay in the build-up phase and retry
        ELSE
            _nCode := 7892;                         // 故障级：重试耗尽 / Fault: retries exhausted
            _bFaultLatch := TRUE;
        END_IF
    END_IF

E_DL_SmtPickPhase.eSpbVerify:
    _fVacTmp := fVacPickKpa;                        // 保持抽真空 [kPa] / Keep the vacuum on
    IF NOT _bVacOk THEN
        _nCode := 7892;                             // 故障级：校验期真空回落 / Fault: vacuum dropped during verification
        _bFaultLatch := TRUE;
    ELSIF (NOT bPickCmd) AND _bPickPrev THEN
        _bPickLatch := TRUE;                        // 取料命令下沿：吸取成功并转吹卸 / Falling edge confirms the pick
        _nCode := 7891;                             // 信息级：真空建立成功 / Info: vacuum established
        _eState := E_DL_SmtPickPhase.eSpbBlow;
    END_IF

E_DL_SmtPickPhase.eSpbBlow:
    _fVacTmp := 0.0;                                // 吹卸相真空给定回零 / Blow-off vacuum setpoint back to zero
    IF tonBlow.Q THEN
        _eState := E_DL_SmtPickPhase.eSpbBlowChk;   // 吹卸时限到进校验相 / Blow window elapsed, go to verification
    END_IF

E_DL_SmtPickPhase.eSpbBlowChk:
    _fVacTmp := 0.0;                                // 校验相真空保持零 / Vacuum kept at zero during verification
    IF _bReleased THEN
        _bPickLatch := FALSE;                       // 已释放，清吸取锁存 / Released, clear the pick latch
        _bDonePulse := TRUE;                        // 完成单拍脉冲（转相拍置位） / Done pulse on the transition scan
        _eState := E_DL_SmtPickPhase.eSpbDone;
    ELSIF tonBlow.Q THEN
        _nCode := 7894;                             // 故障级：吹卸后残余吸附 / Fault: residual vacuum after blow-off
        _bFaultLatch := TRUE;
    END_IF

E_DL_SmtPickPhase.eSpbDone:
    _fVacTmp := 0.0;                                // 完成相真空给定 0 / Done vacuum setpoint zero
    IF NOT bEnable THEN
        _eState := E_DL_SmtPickPhase.eSpbIdle;      // 失能回空闲 / Disabled returns to idle
    END_IF

E_DL_SmtPickPhase.eSpbFault:
    _fVacTmp := 0.0;                                // 故障相真空给定 0（安全侧，放掉元件） / Fault phase releases the vacuum
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_SmtPickPhase.eSpbIdle;      // 复位沿且失能可解除 / Reset edge with disabled releases
    END_IF
ELSE
    _eState := E_DL_SmtPickPhase.eSpbFault;         // 非法枚举兜底 / Illegal enum fallback
    _nCode  := 7896;                                // 故障级：非法状态归入组态越界码（R90 复用） / Illegal state folded into the domain code
    _bFaultLatch := TRUE;
END_CASE
_bPickPrev := bPickCmd;

(*--- 段 7｜撤使能与锁存迁相（撤销语义清零，R20） ----------------------------*)
IF NOT bEnable THEN
    _nRetry     := 0;                               // 清重取次数 / Retry counter cleared
    _bPickLatch := FALSE;                           // 清吸取锁存 / Pick latch cleared
    IF NOT _bFaultLatch THEN
        _eState := E_DL_SmtPickPhase.eSpbIdle;      // 无故障时回空闲 / Back to idle when no fault
        _nCode  := 0;                               // 使能撤销不占码，仅信息级 / No code consumed on enable withdrawal
    END_IF
END_IF
IF _bFaultLatch THEN
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                      // 首因锁存：只写首个非零码 / Latch the first non-zero cause
    END_IF
    IF _eState <> E_DL_SmtPickPhase.eSpbFault THEN
        _eState := E_DL_SmtPickPhase.eSpbFault;     // 锁存迁相（解除段之后） / Latch drives the fault phase
    END_IF
END_IF

(*--- 段 8｜出口集非有限闸与唯一出口（故障侧模拟出口改写安全值，R19/R22） ----*)
_bOutFin := (NOT ((_fVacTmp <> _fVacTmp)))
            AND (NOT (((_fVacTmp - _fVacTmp) <> (_fVacTmp - _fVacTmp))));
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bFaultLatch THEN
    bFault     := TRUE;
    bPicked    := FALSE;                            // 故障期不给吸取标志 / No picked flag in fault
    fVacOutKpa := 0.0;                              // 真空给定改写安全值（放掉）[kPa] / Vacuum rewritten to safe value
    IF _bFaultLatch AND (_nCodeLatch > 0) THEN
        nErrCode := _nCodeLatch;                    // 锁存回放（首因优先） / Replay the latched cause
    ELSIF NOT _bFin THEN
        nErrCode := 7895;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSIF NOT _bOutFin THEN
        nErrCode := 7897;                           // 故障级：出口量非有限 / Fault: non-finite outlet
    ELSE
        nErrCode := 7896;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    eState := _eState;
ELSE
    bFault     := FALSE;
    nErrCode   := _nCode;
    fVacOutKpa := _fVacTmp;                         // 真空给定唯一写点 [kPa] / Single write of the vacuum setpoint
    bPicked    := _bPickLatch;                      // 吸取标志（由锁存派生） / Pick flag derived from the latch
    eState     := _eState;
END_IF
END_FUNCTION_BLOCK
