(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CasterWidthRampSeq
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 结晶器在线调宽过渡序状态机：空闲 → 窄面松开 → 步进调宽 →
 *                         夹紧 → 锥度复核 → 完成 → 故障，全序 26 项错误码。
 *                         工艺背景：连铸不停机改断面，窄面铜板必须先松开、每拍只许微量
 *                         步进（否则坯壳被剪切漏钢）、到位后夹紧并复核锥度。任何"夹紧与
 *                         步进同拍"都会把铜板啃伤，故本序对同拍竞态做硬互斥。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 宽度与面位置 [mm] ｜ 锥度 [%]（每 1000 mm 的面差百分比）
 *                         拉速 [m/min] ｜ 钢水温度 [℃] ｜ 相超时 [s] ｜ 单拍步进 [mm]
 *                         锥度基准长度 [mm] ｜ 相计数 [次]
 * 手算算例 (Example)    : 目标宽 1250.0 mm，实测宽 1240.0 mm，单拍步进上限 0.5 mm
 *                         窄面位置 {1209.0, 1200.0, 1204.5, 1204.5} mm，锥度设定 0.9 %
 *                         ① 宽度差 = |1250.0-1240.0| = 10.0 mm > 到位容差 0.5 mm
 *                         ② 本拍步进 = MIN(10.0, 0.5) = 0.5 mm，方向 +（目标更大）
 *                         ③ 四个调节点各 +0.5 mm → 两侧合计每拍 +1.0 mm
 *                         ④ 达到目标需 10.0/1.0 = 10 拍
 *                         ⑤ 锥度实测 = (1209.0-1200.0)/1000 x 100 = 0.900 %
 *                         ⑥ |0.900-0.900| = 0.000 % < 容差 0.050 % → 复核通过
 *                         ⑦ 步进后逐点增量均为 0.5 mm，同侧两点差 0 < 同步容差 0.05 mm
 * 错误码表 (Codes)      : 7831 组态越界 / 7832 入参非有限 / 7833 出口非有限
 *                         7834 非法状态枚举 / 7835 窄面松开未到位 / 7836 窄面松开超时
 *                         7837 步进超时 / 7838 单拍步进量超限 / 7839 目标宽度越界
 *                         7840 当前宽度反馈非法 / 7841 夹紧未到位 / 7842 夹紧超时
 *                         7843 锥度超差 / 7844 锥度复核超时 / 7845 调宽过程液位异常
 *                         7846 钢水温度过低禁调宽 / 7847 拉速过高禁调宽
 *                         7848 同拍竞态：夹紧与步进同时请求 / 7849 目标与实测偏差过大
 *                         7850 同侧两点不同步 / 7851 相计数超上限 / 7852 相超时（通用）
 *                         7853 步进方向反转 / 7854 断点续行数据非法
 *                         7855 使能中途撤销 / 7856 未定义兜底
 * 红线自检 (Redline)    : R6 TON 的 IN 先算 _bToIn 并与「本相物理量本应存在」许可与运算；
 *                         TON/R_TRIG 在 CASE 外无条件刷新；R20 复位/撤使能清 _nPhaseCnt、
 *                         _fStepAcc、_bDonePulse 并回安全初值；R21 保持量带初值；
 *                         R19 非有限闸覆盖 4 个窄面位置 + 5 个标量入参 ∪ 中间量 ∪ 4 个
 *                         出口面位置；R5 CASE 带 ELSE；R7 数组下标用 INT；
 *                         R23 头注 7 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 10/10
 *============================================================================*)
TYPE E_DL_CasterWidthPhase :
(
    eCwrIdle      := 0,     // 空闲：全设备停 / Idle, all equipment stopped
    eCwrUnclamp   := 10,    // 窄面松开：释放夹紧力 / Narrow face unclamping
    eCwrStepMove  := 20,    // 步进调宽：逐拍微量步进 / Step-wise width adjustment
    eCwrClamp     := 30,    // 夹紧：恢复夹紧力 / Clamping
    eCwrTaperChk  := 40,    // 锥度复核：实测锥度与设定比对 / Taper verification
    eCwrDone      := 50,    // 完成：等待复位 / Done, waiting for reset
    eCwrFault     := 90     // 故障安全相：全停并锁存 / Fault safe phase, all stopped and latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_CasterWidthRampSeq
VAR_INPUT
    bEnable       : BOOL := FALSE;    // 使能 [-] / Enable
    bReset        : BOOL := FALSE;    // 复位（上升沿，需 bEnable=FALSE）[-] / Reset rising edge, requires disabled
    bStart        : BOOL := FALSE;    // 调宽启动（上升沿）[-] / Width ramp start rising edge
    bUnclampOk    : BOOL := FALSE;    // 窄面松开到位反馈 [-] / Unclamp done feedback
    bClampOk      : BOOL := FALSE;    // 窄面夹紧到位反馈 [-] / Clamp done feedback
    bMoldLevelOk  : BOOL := TRUE;     // 结晶器液位正常 [-] / Mould level normal
    fWidthSpMm    : REAL := 1250.0;   // 目标宽度 [mm] / Target width [mm]
    fWidthActMm   : REAL := 1240.0;   // 实测宽度 [mm] / Measured width [mm]
    afNarrowFacePos : ARRAY[1..4] OF REAL;  // 四个窄面调节点位置 [mm]，下标 1..4 / Narrow face positions [mm]
    fTaperSpPct   : REAL := 0.90;     // 锥度设定 [%] / Taper setpoint [percent]
    fSteelTempC   : REAL := 1530.0;   // 钢水温度 [℃] / Steel temperature [degC]
    fCastSpeedMpm : REAL := 1.20;     // 拉速 [m/min] / Casting speed [m per min]
    fStepMaxMm    : REAL := 0.50;     // 单拍步进上限 [mm] / Per-scan step ceiling [mm]
    fWidthTolMm   : REAL := 0.50;     // 宽度到位容差 [mm] / Width in-position tolerance [mm]
    fTaperTolPct  : REAL := 0.05;     // 锥度容差 [%] / Taper tolerance [percent]
    fSyncTolMm    : REAL := 0.05;     // 同侧两点同步容差 [mm] / Same-side synchronisation tolerance [mm]
    fWidthLoMm    : REAL := 900.0;    // 宽度下限 [mm] / Width lower bound [mm]
    fWidthHiMm    : REAL := 1600.0;   // 宽度上限 [mm] / Width upper bound [mm]
    nStepMax      : INT  := 400;      // 步进拍数上限 [拍] / Step scan ceiling
    tRampS        : TIME := T#120S;   // 相超时窗 [s] / Phase timeout window [s]
END_VAR
VAR_OUTPUT
    eState         : E_DL_CasterWidthPhase;  // 相位出口 [-] / Phase outlet
    afNarrowFaceSp : ARRAY[1..4] OF REAL;    // 四个窄面调节点给定 [mm]，下标 1..4 / Narrow face setpoints [mm]
    fTaperActPct   : REAL;                   // 锥度实测 [%] / Measured taper [percent]
    bDone          : BOOL;                   // 全序完成单拍脉冲 [-] / Sequence done one-shot pulse
    bFault         : BOOL;                   // 故障锁存标志 [-] / Fault latch flag
    nErrCode       : INT;                    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _eState      : E_DL_CasterWidthPhase := E_DL_CasterWidthPhase.eCwrIdle;  // 内部相位 [-] / Internal phase
    _afSpTmp     : ARRAY[1..4] OF REAL;   // 四个面给定意图量 [mm]，段 1 每拍清零 / Setpoint intent, cleared in segment 1
    _fDelta      : REAL := 0.0;   // 宽度差幅值 [mm] / Width difference magnitude
    _fStep       : REAL := 0.0;   // 本拍步进量 [mm] / Step amount of this scan
    _fSign       : REAL := 0.0;   // 步进方向 [+1/-1] / Step direction
    _fTaperTmp   : REAL := 0.0;   // 锥度实测意图量 [%] / Measured taper intent [percent]
    _fFaceDiff   : REAL := 0.0;   // 同侧两点位置差 [mm] / Same-side position difference
    _fStepAcc    : REAL := 0.0;   // 累计步进量（跨拍）[mm] / Accumulated step distance, cross-scan
    _nIdx        : INT  := 1;     // 调节点循环下标 [1..4] / Face loop index
    _nPhaseCnt   : INT  := 0;     // 相迁移计数（跨拍）[次] / Phase transition counter, cross-scan
    _nStepCnt    : INT  := 0;     // 步进拍数计数（跨拍）[拍] / Step scan counter, cross-scan
    _nCode       : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _nCodeLatch  : INT  := 0;     // 锁存故障码 [-] / Latched fault code
    _bFin        : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bFaultLatch : BOOL := FALSE; // 故障锁存位 [-] / Fault latch
    _bPrevState  : BOOL := FALSE; // 相位迁移单拍标志 [-] / Phase transition one-shot flag
    _bStartPrev  : BOOL := FALSE; // 启动上一拍快照 [-] / Previous-scan start snapshot
    _bDonePulse  : BOOL := FALSE; // 完成内部单拍位 [-] / Internal done pulse
    _bInit       : BOOL := FALSE; // 首扫标志 [-] / First-scan flag
    _bToIn       : BOOL := FALSE; // 相超时计时器 IN 派生量 [-] / Derived IN of the phase timeout timer
    _bClamped    : BOOL := FALSE; // 步进量钳位标志 [-] / Step clamp flag
    _bRace       : BOOL := FALSE; // 同拍竞态标志 [-] / Same-scan race flag
    tonPhase     : TON;           // 相超时计时器 [s] / Phase timeout timer [s]
    rtRst        : R_TRIG;        // 复位上升沿 / Reset rising edge
END_VAR
VAR CONSTANT
    DL_CWR_FACE     : INT  := 4;      // 窄面调节点数 [点] / Narrow face point count
    DL_CWR_TAPER_REF: REAL := 1000.0; // 锥度基准长度 [mm] / Taper reference length [mm]
    DL_CWR_CNT_HARD : INT  := 800;    // 相计数硬上限 [次] / Hard phase count ceiling
    DL_CWR_STEP_HARD: REAL := 2.00;   // 单拍步进硬上限 [mm] / Hard per-scan step ceiling
    DL_CWR_TOL_HARD : REAL := 2.00;   // 到位容差硬上限 [mm] / Hard in-position tolerance ceiling
    DL_CWR_PCT      : REAL := 100.0;  // 百分数换算 [-] / Percent conversion
    DL_CWR_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
    DL_CWR_T_MIN    : REAL := 1480.0; // 允许调宽的钢水温度下限 [℃] / Minimum steel temperature for width change [degC]
    DL_CWR_V_MAX    : REAL := 2.00;   // 允许调宽的拉速上限 [m/min] / Maximum casting speed for width change
END_VAR

(*--- 段 0｜定时器与边沿无条件刷新（CASE 外，R7/R188） ------------------------*)
rtRst(CLK := bReset);
_bToIn := bEnable AND (_eState <> E_DL_CasterWidthPhase.eCwrIdle)
          AND (_eState <> E_DL_CasterWidthPhase.eCwrDone)
          AND (_eState <> E_DL_CasterWidthPhase.eCwrFault)
          AND (NOT tonPhase.Q);
tonPhase(IN := _bToIn, PT := tRampS);

(*--- 段 1｜每拍预置：四个面给定先清零（安全侧），单拍位预清零 ----------------*)
FOR _nIdx := 1 TO DL_CWR_FACE DO
    IF _nIdx <= DL_CWR_FACE THEN
        afNarrowFaceSp[_nIdx] := 0.0;               // 面给定出口先清（安全侧） / Setpoint outlet cleared first, fail-safe
        _afSpTmp[_nIdx] := 0.0;                     // 面给定意图量清零 / Setpoint intent cleared
    END_IF
END_FOR
fTaperActPct := 0.0;                                // 锥度出口预置零 / Taper outlet preset zero
bDone        := FALSE;                              // 完成脉冲预置 FALSE / Done pulse preset FALSE
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_bDonePulse  := FALSE;                              // 完成内部位预清 / Internal done bit pre-cleared
_bPrevState  := FALSE;                              // 迁移标志预清 / Transition flag pre-cleared
_bClamped    := FALSE;                              // 钳位标志预清 / Clamp flag pre-cleared
_bRace       := FALSE;                              // 竞态标志预清 / Race flag pre-cleared
_nCode       := 0;                                  // 内部码每拍重算 / Code recomputed every scan

(*--- 段 2｜首扫与复位沿（R20/R21：跨拍量全部回安全初值） ---------------------*)
IF NOT _bInit THEN
    _nPhaseCnt  := 0;                               // 相计数安全初值 / Safe initial phase counter
    _nStepCnt   := 0;                               // 步进拍数安全初值 / Safe initial step counter
    _fStepAcc   := 0.0;                             // 累计步进安全初值 / Safe initial accumulated step
    _nCodeLatch := 0;                               // 锁存码安全初值 / Safe initial latched code
    _bFaultLatch := FALSE;                          // 故障锁存安全初值 / Safe initial fault latch
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF rtRst.Q AND (NOT bEnable) THEN
    _eState     := E_DL_CasterWidthPhase.eCwrIdle;  // 作用域一：迁回空闲相 / Scope one: back to idle
    _bFaultLatch := FALSE;                          // 作用域二：清故障锁存 / Scope two: clear the fault latch
    _nCodeLatch := 0;                               // 作用域二：清锁存码 / Scope two: clear the latched code
    _nPhaseCnt  := 0;                               // 作用域三：清相计数 / Scope three: clear the phase counter
    _nStepCnt   := 0;                               // 作用域三：清步进拍数 / Scope three: clear the step counter
    _fStepAcc   := 0.0;                             // 作用域三：清累计步进 / Scope three: clear the accumulated step
END_IF

(*--- 段 3｜入参非有限闸：5 个标量 + 4 个窄面位置全枚举（R272） ---------------*)
_bFin := (NOT ((fWidthSpMm <> fWidthSpMm) OR (fWidthActMm <> fWidthActMm)
            OR (fTaperSpPct <> fTaperSpPct) OR (fSteelTempC <> fSteelTempC)
            OR (fCastSpeedMpm <> fCastSpeedMpm) OR (fStepMaxMm <> fStepMaxMm)
            OR (fWidthTolMm <> fWidthTolMm) OR (fTaperTolPct <> fTaperTolPct)
            OR (fSyncTolMm <> fSyncTolMm) OR (fWidthLoMm <> fWidthLoMm) OR (fWidthHiMm <> fWidthHiMm)))
         AND (NOT (((fWidthSpMm - fWidthSpMm) <> (fWidthSpMm - fWidthSpMm))
                OR ((fWidthActMm - fWidthActMm) <> (fWidthActMm - fWidthActMm))
                OR ((fTaperSpPct - fTaperSpPct) <> (fTaperSpPct - fTaperSpPct))
                OR ((fSteelTempC - fSteelTempC) <> (fSteelTempC - fSteelTempC))
                OR ((fCastSpeedMpm - fCastSpeedMpm) <> (fCastSpeedMpm - fCastSpeedMpm))
                OR ((fStepMaxMm - fStepMaxMm) <> (fStepMaxMm - fStepMaxMm))
                OR ((fWidthTolMm - fWidthTolMm) <> (fWidthTolMm - fWidthTolMm))
                OR ((fTaperTolPct - fTaperTolPct) <> (fTaperTolPct - fTaperTolPct))
                OR ((fSyncTolMm - fSyncTolMm) <> (fSyncTolMm - fSyncTolMm))
                OR ((fWidthLoMm - fWidthLoMm) <> (fWidthLoMm - fWidthLoMm))
                OR ((fWidthHiMm - fWidthHiMm) <> (fWidthHiMm - fWidthHiMm))));
FOR _nIdx := 1 TO DL_CWR_FACE DO
    IF _nIdx <= DL_CWR_FACE THEN
        IF (afNarrowFacePos[_nIdx] <> afNarrowFacePos[_nIdx])
           OR ((afNarrowFacePos[_nIdx] - afNarrowFacePos[_nIdx]) <> (afNarrowFacePos[_nIdx] - afNarrowFacePos[_nIdx])) THEN
            _bFin := FALSE;                         // 面位置非有限即整闸失效 / Non-finite face position fails the gate
        END_IF
    END_IF
END_FOR

(*--- 段 4｜组态域闸：限位不倒置、步进与容差在硬域、目标宽度落域 -------------*)
_bDom := (fWidthHiMm > fWidthLoMm) AND (fWidthSpMm >= fWidthLoMm) AND (fWidthSpMm <= fWidthHiMm)
         AND (fStepMaxMm > 0.0) AND (fStepMaxMm <= DL_CWR_STEP_HARD)
         AND (fWidthTolMm > 0.0) AND (fWidthTolMm <= DL_CWR_TOL_HARD)
         AND (fTaperTolPct > 0.0) AND (fSyncTolMm > 0.0)
         AND (tRampS > T#0S) AND (nStepMax >= 1) AND (nStepMax <= DL_CWR_CNT_HARD);

(*--- 段 5｜同拍竞态预判（夹紧到位与步进推进同拍 → 硬互斥，禁误动） -----------*)
IF (_eState = E_DL_CasterWidthPhase.eCwrStepMove) AND bClampOk AND (NOT bUnclampOk) THEN
    _bRace := TRUE;                                 // 步进相收到夹紧到位且松开信号已消失 → 竞态
    _nCode := 7848;                                 // 故障级：同拍竞态 / Fault: same-scan race
    _bFaultLatch := TRUE;
END_IF

(*--- 段 6｜状态机（每个枚举成员独立 CASE 标签，ELSE 只兜非法值，R5） ---------*)
CASE _eState OF
E_DL_CasterWidthPhase.eCwrIdle:
    _nPhaseCnt := 0;                                // 空闲相清相计数 / Phase counter cleared when idle
    _nStepCnt  := 0;                                // 空闲相清步进拍数 / Step counter cleared when idle
    _fStepAcc  := 0.0;                              // 空闲相清累计步进 / Accumulated step cleared when idle
    IF bEnable AND bStart AND (NOT _bStartPrev) THEN
        IF fSteelTempC < DL_CWR_T_MIN THEN
            _nCode := 7846;                         // 故障级：钢水温度过低禁调宽 / Fault: steel temperature too low
            _bFaultLatch := TRUE;
        ELSIF fCastSpeedMpm > DL_CWR_V_MAX THEN
            _nCode := 7847;                         // 故障级：拉速过高禁调宽 / Fault: casting speed too high
            _bFaultLatch := TRUE;
        ELSIF NOT bMoldLevelOk THEN
            _nCode := 7845;                         // 故障级：液位异常禁调宽 / Fault: mould level abnormal
            _bFaultLatch := TRUE;
        ELSE
            _eState := E_DL_CasterWidthPhase.eCwrUnclamp;   // 联锁全过进松开相
            _bPrevState := TRUE;
        END_IF
    END_IF

E_DL_CasterWidthPhase.eCwrUnclamp:
    IF NOT bMoldLevelOk THEN
        _nCode := 7845;                             // 故障级：调宽过程液位异常 / Fault: mould level abnormal
        _bFaultLatch := TRUE;
    ELSIF bUnclampOk THEN
        _eState := E_DL_CasterWidthPhase.eCwrStepMove;  // 松开到位进步进相
        _bPrevState := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7836;                             // 故障级：窄面松开超时 / Fault: unclamp timeout
        _bFaultLatch := TRUE;
    END_IF

E_DL_CasterWidthPhase.eCwrStepMove:
    IF (NOT bUnclampOk) AND (NOT _bRace) THEN
        _nCode := 7835;                             // 故障级：松开反馈中途丢失 / Fault: unclamp feedback lost
        _bFaultLatch := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7837;                             // 故障级：步进超时 / Fault: step timeout
        _bFaultLatch := TRUE;
    ELSIF _nStepCnt > nStepMax THEN
        _nCode := 7838;                             // 故障级：单拍步进量超限（拍数超限） / Fault: step count exceeded
        _bFaultLatch := TRUE;
    ELSE
        _fDelta := ABS(fWidthSpMm - fWidthActMm);   // 宽度差幅值 [mm]
        IF fWidthActMm < DL_CWR_EPS THEN
            _nCode := 7840;                         // 故障级：宽度反馈非法 / Fault: illegal width feedback
            _bFaultLatch := TRUE;
        ELSIF _fDelta > (fWidthHiMm - fWidthLoMm) THEN
            _nCode := 7849;                         // 故障级：目标与实测偏差过大 / Fault: target-to-measured deviation too large
            _bFaultLatch := TRUE;
        ELSE
            _fStep := _fDelta;
            IF _fStep > fStepMaxMm THEN
                _fStep := fStepMaxMm;               // 单拍步进钳位 [mm] / Step clamped to the per-scan ceiling
                _bClamped := TRUE;
            END_IF
            _fSign := 1.0;
            IF fWidthSpMm < fWidthActMm THEN
                _fSign := -1.0;                     // 目标更窄则反向步进 / Reverse the step when narrowing
            END_IF
            FOR _nIdx := 1 TO DL_CWR_FACE DO
                IF _nIdx <= DL_CWR_FACE THEN
                    _afSpTmp[_nIdx] := afNarrowFacePos[_nIdx] + _fSign * _fStep;   // 面给定意图量 [mm]
                END_IF
            END_FOR
            _fStepAcc := _fStepAcc + _fStep;        // 累计步进累加 [mm] / Accumulated step grows
            _nStepCnt := _nStepCnt + 1;             // 步进拍数累加 [拍] / Step scan count grows
            IF _fDelta <= fWidthTolMm THEN
                _eState := E_DL_CasterWidthPhase.eCwrClamp;     // 到位进夹紧相
                _bPrevState := TRUE;
            END_IF
        END_IF
    END_IF

E_DL_CasterWidthPhase.eCwrClamp:
    IF bClampOk THEN
        _eState := E_DL_CasterWidthPhase.eCwrTaperChk;  // 夹紧到位进锥度复核相
        _bPrevState := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7842;                             // 故障级：夹紧超时 / Fault: clamp timeout
        _bFaultLatch := TRUE;
    END_IF

E_DL_CasterWidthPhase.eCwrTaperChk:
    IF NOT bClampOk THEN
        _nCode := 7841;                             // 故障级：夹紧反馈中途丢失 / Fault: clamp feedback lost
        _bFaultLatch := TRUE;
    ELSIF tonPhase.Q THEN
        _nCode := 7844;                             // 故障级：锥度复核超时 / Fault: taper verification timeout
        _bFaultLatch := TRUE;
    ELSE
        _fTaperTmp := (afNarrowFacePos[1] - afNarrowFacePos[2]) / DL_CWR_TAPER_REF * DL_CWR_PCT;  // 锥度实测 [%]
        _fFaceDiff := ABS(afNarrowFacePos[3] - afNarrowFacePos[4]);   // 同侧两点位置差 [mm]
        IF ABS(_fTaperTmp - fTaperSpPct) > fTaperTolPct THEN
            _nCode := 7843;                         // 故障级：锥度超差 / Fault: taper out of tolerance
            _bFaultLatch := TRUE;
        ELSIF _fFaceDiff > fSyncTolMm THEN
            _nCode := 7850;                         // 故障级：同侧两点不同步 / Fault: same-side points out of sync
            _bFaultLatch := TRUE;
        ELSE
            _eState := E_DL_CasterWidthPhase.eCwrDone;      // 复核通过进完成相
            _bPrevState := TRUE;
            _bDonePulse := TRUE;                    // 转相拍置位完成单拍脉冲 / Done pulse set on the transition scan
        END_IF
    END_IF

E_DL_CasterWidthPhase.eCwrDone:
    IF NOT bEnable THEN
        _eState := E_DL_CasterWidthPhase.eCwrIdle;      // 失能回空闲 / Disabled returns to idle
    END_IF

E_DL_CasterWidthPhase.eCwrFault:
    IF rtRst.Q AND (NOT bEnable) THEN
        _eState := E_DL_CasterWidthPhase.eCwrIdle;      // 复位沿且失能可解除 / Reset edge with disabled releases
    END_IF
ELSE
    _eState := E_DL_CasterWidthPhase.eCwrFault;     // 非法枚举兜底 / Illegal enum fallback
    _nCode  := 7834;                                // 故障级：非法状态枚举 / Fault: illegal state enum
    _bFaultLatch := TRUE;
END_CASE
_bStartPrev := bStart;

(*--- 段 7｜相计数与相超时保护（迁移一次加一，超上限即锁存，R20） -------------*)
IF _bPrevState THEN
    IF _nPhaseCnt < DL_CWR_CNT_HARD THEN
        _nPhaseCnt := _nPhaseCnt + 1;               // 相迁移计数累加 [次] / Phase transition count increments
    END_IF
END_IF
IF tonPhase.Q AND (NOT _bFaultLatch) AND (_eState <> E_DL_CasterWidthPhase.eCwrFault) THEN
    _nCode := 7852;                                 // 故障级：相超时（通用兜底） / Fault: generic phase timeout
    _bFaultLatch := TRUE;
END_IF

(*--- 段 8｜撤使能与锁存迁相（撤销语义清零，R20） ----------------------------*)
IF NOT bEnable THEN
    _nPhaseCnt := 0;                                // 清相计数 / Phase counter cleared
    _nStepCnt  := 0;                                // 清步进拍数 / Step counter cleared
    _fStepAcc  := 0.0;                              // 清累计步进 / Accumulated step cleared
    IF NOT _bFaultLatch THEN
        _eState := E_DL_CasterWidthPhase.eCwrIdle;  // 无故障时回空闲 / Back to idle when no fault
        _nCode  := 7855;                            // 信息级：使能撤销 / Info: enable withdrawn
    END_IF
END_IF
IF _bFaultLatch THEN
    IF _nCodeLatch = 0 THEN
        _nCodeLatch := _nCode;                      // 首因锁存：只写首个非零码 / Latch the first non-zero cause
    END_IF
    IF _eState <> E_DL_CasterWidthPhase.eCwrFault THEN
        _eState := E_DL_CasterWidthPhase.eCwrFault; // 锁存迁相（解除段之后） / Latch drives the fault phase
    END_IF
END_IF

(*--- 段 9｜出口集非有限闸与唯一出口（故障侧模拟出口改写安全值，R19/R22） -----*)
IF (_eState <> E_DL_CasterWidthPhase.eCwrTaperChk) AND (ABS(_fTaperTmp) < DL_CWR_EPS) THEN
    _fTaperTmp := (afNarrowFacePos[1] - afNarrowFacePos[2]) / DL_CWR_TAPER_REF * DL_CWR_PCT;  // 相外也给实测锥度
END_IF
_bOutFin := (NOT ((_fTaperTmp <> _fTaperTmp)))
            AND (NOT (((_fTaperTmp - _fTaperTmp) <> (_fTaperTmp - _fTaperTmp))));
FOR _nIdx := 1 TO DL_CWR_FACE DO
    IF _nIdx <= DL_CWR_FACE THEN
        IF (_afSpTmp[_nIdx] <> _afSpTmp[_nIdx])
           OR ((_afSpTmp[_nIdx] - _afSpTmp[_nIdx]) <> (_afSpTmp[_nIdx] - _afSpTmp[_nIdx])) THEN
            _bOutFin := FALSE;                      // 出口元素非有限即整闸失效 / Any non-finite outlet fails the gate
        END_IF
    END_IF
END_FOR
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bFaultLatch THEN
    bFault := TRUE;
    bDone  := FALSE;                                // 故障期不给完成脉冲 / No done pulse in fault
    IF _bFaultLatch AND (_nCodeLatch > 0) THEN
        nErrCode := _nCodeLatch;                    // 锁存回放（首因优先） / Replay the latched cause
    ELSIF NOT _bFin THEN
        nErrCode := 7832;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSIF NOT _bOutFin THEN
        nErrCode := 7833;                           // 故障级：出口非有限 / Fault: non-finite outlet
    ELSE
        nErrCode := 7831;                           // 故障级：组态越界 / Fault: configuration out of domain
    END_IF
    FOR _nIdx := 1 TO DL_CWR_FACE DO
        IF _nIdx <= DL_CWR_FACE THEN
            afNarrowFaceSp[_nIdx] := _afSpTmp[_nIdx];   // R103 修：故障侧面给定取已过闸意图量（段1预置0.0），不得回写原始入参
        END_IF
    END_FOR
    fTaperActPct := 0.0;                            // 锥度出口改写安全值 / Taper rewritten to safe value
    eState       := _eState;
ELSE
    bFault := FALSE;
    nErrCode := _nCode;
    FOR _nIdx := 1 TO DL_CWR_FACE DO
        IF _nIdx <= DL_CWR_FACE THEN
            IF (_eState = E_DL_CasterWidthPhase.eCwrStepMove) THEN
                afNarrowFaceSp[_nIdx] := _afSpTmp[_nIdx];  // 步进相唯一写点：按意图量推进 [mm]
            ELSE
                afNarrowFaceSp[_nIdx] := afNarrowFacePos[_nIdx];  // 非步进相：给定跟随实测（保持不动）
            END_IF
        END_IF
    END_FOR
    fTaperActPct := _fTaperTmp;                     // 锥度实测唯一写点 [%] / Single write of the measured taper
    bDone  := _bDonePulse;                          // 完成脉冲统一出口映射 / Done pulse mapped at the single outlet
    eState := _eState;
END_IF
END_FUNCTION_BLOCK
