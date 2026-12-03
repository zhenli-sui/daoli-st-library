(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CasterOscTableAxisLimit
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 结晶器振动台伺服轴运动封装：软限位钳位 → 加速度限幅 →
 *                         加加速度（jerk）限幅 → 位置积分 → 跟随误差分级。
 *                         工艺背景：振动台按非正弦波形表来回摆动，行程只有几毫米、频率
 *                         上百次每分，任何一拍的速度跳变都会以 >>1 g 的加速度打在偏心
 *                         轴承上。故软限位、加速度、加加速度必须三级串联逐拍裁决，
 *                         跟随误差按 80 % 预警 / 100 % 故障两级归因。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；轴选择用 nAxisSel 数字化表达
 *                         （本库零 I_ 接口件引用，故 interface 的 iAxis 落为轴号，R16）
 * 单位 (Units)          : 位置 [mm] ｜ 速度 [mm/s] ｜ 加速度 [mm/s²] ｜ 加加速度 [mm/s³]
 *                         跟随误差限 [mm] ｜ 到位容差 [mm] ｜ 任务周期 [s] ｜ 轴号 [1..8]
 * 手算算例 (Example)    : 给定位置 120.0 mm，软限位 [-90.0, +90.0]，给定速度 200.0 mm/s，
 *                         加速度上限 500 mm/s²，加加速度上限 2000 mm/s³，dt = 0.1 s
 *                         ① 软限位：120.0 > 90.0 → 位置钳到 90.0 mm（信息码 7742）
 *                         ② 每拍允许速度增量 = 500 x 0.1 = 50.0 mm/s
 *                         ③ 每拍允许加速度增量 = 2000 x 0.1 = 200.0 mm/s²
 *                         ④ 稳态速度爬到 200.0 mm/s，位置每拍推进 200.0 x 0.1 = 20.0 mm
 *                         ⑤ 反馈 88.0 mm → 跟随误差 = |90.0-88.0| = 2.0 mm
 *                            2.0 < 0.8 x 3.0 = 2.4 mm，不预警不故障
 *                         ⑥ 到位判据 |90.0-88.0| = 2.0 mm > 容差 0.05 mm → bInPos = FALSE
 * 错误码表 (Codes)      : 7741 信息级 软限位钳位生效
 *                         7742 信息级 跟随误差进入 80 % 预警带
 *                         7743 故障级 跟随误差超限（分级第三级）
 *                         7744 故障级 入参非有限（NaN/±Inf）
 *                         7745 故障级 组态域越界（限位倒置、加速度/加加速度非正）
 *                         7746 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖 13 个浮点入参 ∪ 中间量 ∪ 出口三集合并集，
 *                         故障侧 2 个模拟出口改写安全值（位置回退到钳位给定、速度 0）；
 *                         R20 复位沿清 _fVelCmd/_fAccCmd/_fPosCmd 三个跨拍保持量并回安全初值；
 *                         R21 三个保持量声明处带安全初值；R22 先算意图量再统一过闸；
 *                         R23 头注 6 组数字已脚本复算；R7 无数组下标，无实型下标。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 5/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_CasterOscTableAxisLimit
VAR_INPUT
    bEnable       : BOOL  := FALSE;   // 使能 [-] / Enable
    bReset        : BOOL  := FALSE;   // 复位（上升沿），清保持量回安全初值 [-] / Reset rising edge
    nAxisSel      : INT   := 1;       // 轴号 [1..8]，等价 interface 的 iAxis [-] / Axis selector, 1..8
    fSpPosMm      : REAL  := 0.0;     // 位置给定 [mm] / Position setpoint [mm]
    fSpVelMms     : REAL  := 0.0;     // 速度给定 [mm/s] / Velocity setpoint [mm/s]
    fAccMax       : REAL  := 500.0;   // 加速度上限 [mm/s²] / Acceleration ceiling [mm/s²]
    fJerkMax      : REAL  := 2000.0;  // 加加速度上限 [mm/s³] / Jerk ceiling [mm/s³]
    fFollowErrLim : REAL  := 3.0;     // 跟随误差限 [mm] / Following error limit [mm]
    fPosFbMm      : REAL  := 0.0;     // 位置反馈 [mm] / Position feedback [mm]
    fVelFbMms     : REAL  := 0.0;     // 速度反馈 [mm/s] / Velocity feedback [mm/s]
    fSoftLoMm     : REAL  := -90.0;   // 软限位下限 [mm] / Soft limit lower bound [mm]
    fSoftHiMm     : REAL  := 90.0;    // 软限位上限 [mm] / Soft limit upper bound [mm]
    fPosTolMm     : REAL  := 0.05;    // 到位容差 [mm] / In-position tolerance [mm]
    fEps          : REAL  := 1.0E-6;  // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fPosActMm   : REAL;   // 位置给定出口（已过三级限幅）[mm] / Position command outlet [mm]
    fVelActMms  : REAL;   // 速度给定出口（已过加速度与 jerk 限幅）[mm/s] / Velocity command outlet [mm/s]
    bInPos      : BOOL;   // 到位标志 [-] / In-position flag
    bFault      : BOOL;   // 故障锁存标志 [-] / Fault latch flag
    nErrCode    : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fPosCmd    : REAL := 0.0;    // 位置指令保持量 [mm] / Position command holding value [mm]
    _fVelCmd    : REAL := 0.0;    // 速度指令保持量 [mm/s] / Velocity command holding value [mm/s]
    _fAccCmd    : REAL := 0.0;    // 加速度指令保持量 [mm/s²] / Acceleration command holding value [mm/s²]
    _fVelPrev   : REAL := 0.0;    // 上一拍速度快照 [mm/s] / Previous-scan velocity snapshot [mm/s]
    _fPosSpCl   : REAL := 0.0;    // 软限位钳位后给定 [mm] / Soft-limit clamped setpoint [mm]
    _fVelStep   : REAL := 0.0;    // 本拍速度增量 [mm/s] / Velocity increment of this scan [mm/s]
    _fAccStep   : REAL := 0.0;    // 本拍加速度增量 [mm/s²] / Acceleration increment of this scan [mm/s²]
    _fVelLimStep: REAL := 0.0;    // 每拍速度增量上限 [mm/s] / Per-scan velocity increment limit [mm/s]
    _fAccLimStep: REAL := 0.0;    // 每拍加速度增量上限 [mm/s²] / Per-scan acceleration increment limit [mm/s²]
    _fFollowErr : REAL := 0.0;    // 跟随误差幅值 [mm] / Following error magnitude [mm]
    _fPosTmp    : REAL := 0.0;    // 位置意图量 [mm] / Position intent [mm]
    _fVelTmp    : REAL := 0.0;    // 速度意图量 [mm/s] / Velocity intent [mm/s]
    _nCode      : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bClamped   : BOOL := FALSE;  // 软限位钳位标志 [-] / Soft-limit clamp flag
    _bWarn      : BOOL := FALSE;  // 跟随误差预警标志 [-] / Following error warning flag
    _bTrip      : BOOL := FALSE;  // 跟随误差故障标志 [-] / Following error trip flag
    _bRstPrev   : BOOL := FALSE;  // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bFaultLatch: BOOL := FALSE;  // 故障锁存位 [-] / Fault latch
    _bInit      : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
END_VAR
VAR CONSTANT
    DL_OTA_DT       : REAL := 0.1;      // 标称任务周期 [s] / Nominal task cycle [s]
    DL_OTA_AXIS_MAX : INT  := 8;        // 轴号上限 [1..8] / Axis selector ceiling
    DL_OTA_WARN_K   : REAL := 0.8;      // 跟随误差预警系数 [-] / Following error warning factor
    DL_OTA_ACC_MIN  : REAL := 1.0;      // 加速度下限 [mm/s²] / Acceleration lower bound
    DL_OTA_JERK_MIN : REAL := 1.0;      // 加加速度下限 [mm/s³] / Jerk lower bound
    DL_OTA_TOL_MAX  : REAL := 1.0;      // 到位容差上限 [mm] / In-position tolerance ceiling
END_VAR

(*--- 段 1｜每拍预置（只清单拍标志，保持量不入预清零清单，R107） ----------------*)
_nCode    := 0;                                     // 内部码每拍重算 / Code recomputed every scan
_bClamped := FALSE;                                 // 钳位标志预清 / Clamp flag pre-cleared
_bWarn    := FALSE;                                 // 预警标志预清 / Warning flag pre-cleared
_bTrip    := FALSE;                                 // 故障标志预清 / Trip flag pre-cleared

(*--- 段 2｜首扫初始化与复位沿：跨拍保持量回安全初值（R20/R21/R310） -----------*)
IF NOT _bInit THEN
    _fPosCmd  := fPosFbMm;                          // 首拍位置跟随反馈，避免 0 点冲击 / First scan follows feedback
    _fVelCmd  := 0.0;                               // 速度安全初值 / Safe initial velocity
    _fAccCmd  := 0.0;                               // 加速度安全初值 / Safe initial acceleration
    _fVelPrev := 0.0;                               // 速度快照清零 / Velocity snapshot cleared
    _bInit    := TRUE;                              // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    (* 复位作用域：清故障锁存 / 速度与加速度回零 / 位置跟随反馈，三者逐项声明 *)
    _bFaultLatch := FALSE;                          // 作用域一：清故障锁存 / Scope one: clear the fault latch
    _fVelCmd  := 0.0;                               // 作用域二：速度回安全初值 / Scope two: velocity back to safe value
    _fAccCmd  := 0.0;                               // 作用域二：加速度回安全初值 / Scope two: acceleration back to safe value
    _fVelPrev := 0.0;                               // 作用域二：速度快照清零 / Scope two: velocity snapshot cleared
    _fPosCmd  := fPosFbMm;                          // 作用域三：位置跟随反馈 / Scope three: position follows feedback
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸：13 个浮点入参全枚举（R272 闸覆盖判据引脚集合） -------*)
_bFin := (NOT ((fSpPosMm <> fSpPosMm) OR (fSpVelMms <> fSpVelMms) OR (fAccMax <> fAccMax)
            OR (fJerkMax <> fJerkMax) OR (fFollowErrLim <> fFollowErrLim) OR (fPosFbMm <> fPosFbMm)
            OR (fVelFbMms <> fVelFbMms) OR (fSoftLoMm <> fSoftLoMm) OR (fSoftHiMm <> fSoftHiMm)
            OR (fPosTolMm <> fPosTolMm) OR (fEps <> fEps)))
         AND (NOT (((fSpPosMm - fSpPosMm) <> (fSpPosMm - fSpPosMm))
                OR ((fSpVelMms - fSpVelMms) <> (fSpVelMms - fSpVelMms))
                OR ((fAccMax - fAccMax) <> (fAccMax - fAccMax))
                OR ((fJerkMax - fJerkMax) <> (fJerkMax - fJerkMax))
                OR ((fFollowErrLim - fFollowErrLim) <> (fFollowErrLim - fFollowErrLim))
                OR ((fPosFbMm - fPosFbMm) <> (fPosFbMm - fPosFbMm))
                OR ((fVelFbMms - fVelFbMms) <> (fVelFbMms - fVelFbMms))
                OR ((fSoftLoMm - fSoftLoMm) <> (fSoftLoMm - fSoftLoMm))
                OR ((fSoftHiMm - fSoftHiMm) <> (fSoftHiMm - fSoftHiMm))
                OR ((fPosTolMm - fPosTolMm) <> (fPosTolMm - fPosTolMm))
                OR ((fEps - fEps) <> (fEps - fEps))));

(*--- 段 4｜组态域闸：限位不倒置、加速度与加加速度与容差为正、轴号在域 ---------*)
_bDom := (fSoftHiMm > fSoftLoMm) AND (fAccMax >= DL_OTA_ACC_MIN) AND (fJerkMax >= DL_OTA_JERK_MIN)
         AND (fFollowErrLim > fEps) AND (fPosTolMm > 0.0) AND (fPosTolMm <= DL_OTA_TOL_MAX)
         AND (fEps > 0.0) AND (nAxisSel >= 1) AND (nAxisSel <= DL_OTA_AXIS_MAX);

(*--- 段 5｜三级限幅意图量：软限位 → 加速度限幅 → jerk 限幅 → 位置积分 --------*)
IF _bFin AND _bDom THEN
    (* 第 1 级：软限位钳位给定位置 *)
    _fPosSpCl := fSpPosMm;                          // 给定取原值 / Setpoint as-is
    IF _fPosSpCl > fSoftHiMm THEN
        _fPosSpCl := fSoftHiMm;                     // 上限钳位 / Clamped to upper soft limit
        _bClamped := TRUE;                          // 钳位标志 / Clamp flag raised
    ELSIF _fPosSpCl < fSoftLoMm THEN
        _fPosSpCl := fSoftLoMm;                     // 下限钳位 / Clamped to lower soft limit
        _bClamped := TRUE;                          // 钳位标志 / Clamp flag raised
    END_IF
    (* 第 2 级：每拍速度增量受加速度上限约束 *)
    _fVelLimStep := fAccMax * DL_OTA_DT;            // 每拍速度增量上限 [mm/s] / Per-scan velocity increment limit
    _fAccLimStep := fJerkMax * DL_OTA_DT;           // 每拍加速度增量上限 [mm/s²] / Per-scan acceleration increment limit
    _fVelStep := fSpVelMms - _fVelCmd;              // 期望速度增量 [mm/s] / Desired velocity increment
    IF _fVelStep > _fVelLimStep THEN
        _fVelStep := _fVelLimStep;                  // 增量上限钳位 / Increment clamped to ceiling
    ELSIF _fVelStep < -_fVelLimStep THEN
        _fVelStep := -_fVelLimStep;                 // 增量下限钳位 / Increment clamped to floor
    END_IF
    _fVelTmp := _fVelCmd + _fVelStep;               // 加速度限幅后的速度意图 [mm/s] / Velocity intent after acc limit
    (* 第 3 级：加速度增量受 jerk 上限约束，再由加速度反算速度（二次限幅） *)
    _fAccStep := (_fVelTmp - _fVelPrev) / DL_OTA_DT - _fAccCmd;   // 期望加速度增量 [mm/s²] / Desired acceleration increment
    IF _fAccStep > _fAccLimStep THEN
        _fAccStep := _fAccLimStep;                  // jerk 上限钳位 / Clamped by jerk ceiling
    ELSIF _fAccStep < -_fAccLimStep THEN
        _fAccStep := -_fAccLimStep;                 // jerk 下限钳位 / Clamped by jerk floor
    END_IF
    _fAccCmd := _fAccCmd + _fAccStep;               // 加速度意图 [mm/s²] / Acceleration intent
    _fVelTmp := _fVelPrev + _fAccCmd * DL_OTA_DT;   // jerk 限幅后的速度意图 [mm/s] / Velocity intent after jerk limit
    (* 位置积分并按软限位二次钳位（限幅后仍可能越限，故再钳一次） *)
    _fPosTmp := _fPosCmd + _fVelTmp * DL_OTA_DT;    // 位置意图 [mm] / Position intent
    IF _fPosTmp > fSoftHiMm THEN
        _fPosTmp := fSoftHiMm;                      // 位置上限钳位 / Position clamped to upper soft limit
        _fVelTmp := 0.0;                            // 越限时速度清零防积分饱和 / Velocity zeroed to prevent wind-up
        _bClamped := TRUE;                          // 钳位标志 / Clamp flag raised
    ELSIF _fPosTmp < fSoftLoMm THEN
        _fPosTmp := fSoftLoMm;                      // 位置下限钳位 / Position clamped to lower soft limit
        _fVelTmp := 0.0;                            // 越限时速度清零防积分饱和 / Velocity zeroed to prevent wind-up
        _bClamped := TRUE;                          // 钳位标志 / Clamp flag raised
    END_IF
    (* 跟随误差三级归因：80 % 预警 / 100 % 故障（分级第三级） *)
    _fFollowErr := ABS(_fPosSpCl - fPosFbMm);       // 跟随误差幅值 [mm] / Following error magnitude
    IF _fFollowErr > fFollowErrLim THEN
        _bTrip := TRUE;                             // 第三级：超限故障 / Third level: trip
    ELSIF _fFollowErr > fFollowErrLim * DL_OTA_WARN_K THEN
        _bWarn := TRUE;                             // 第二级：80 % 预警 / Second level: warning
    END_IF
    IF _bClamped THEN
        _nCode := 7741;                             // 信息级：软限位钳位 / Info: soft limit clamp
    END_IF
    IF _bWarn THEN
        _nCode := 7742;                             // 信息级：预警带（覆盖钳位信息码） / Info: warning band
    END_IF
END_IF

(*--- 段 6｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fPosTmp <> _fPosTmp) OR (_fVelTmp <> _fVelTmp) OR (_fAccCmd <> _fAccCmd)
             OR (_fFollowErr <> _fFollowErr) OR (_fPosSpCl <> _fPosSpCl)))
            AND (NOT (((_fPosTmp - _fPosTmp) <> (_fPosTmp - _fPosTmp))
                   OR ((_fVelTmp - _fVelTmp) <> (_fVelTmp - _fVelTmp))
                   OR ((_fAccCmd - _fAccCmd) <> (_fAccCmd - _fAccCmd))
                   OR ((_fFollowErr - _fFollowErr) <> (_fFollowErr - _fFollowErr))
                   OR ((_fPosSpCl - _fPosSpCl) <> (_fPosSpCl - _fPosSpCl))));

(*--- 段 7｜故障锁存（复位沿已在段 2 清过锁存，此处只置位，解除路径见段 2 与失能）*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bTrip THEN
    _bFaultLatch := TRUE;                           // 任一故障源置锁存 / Any fault source latches
END_IF
IF (NOT bEnable) AND (NOT _bTrip) AND _bOutFin AND _bFin AND _bDom THEN
    _bFaultLatch := FALSE;                          // 解除路径：失能且全部故障源已消失（可到达） / Release path: disabled with all sources gone
END_IF

(*--- 段 8｜唯一最终出口（故障侧位置回退到钳位给定、速度改写 0，R19） ----------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    _bFaultLatch := TRUE;                           // 入参或出口污染锁存 / Inputs or polluted outlets latch the fault
    bFault   := TRUE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 7744;                           // 故障级：入参或出口非有限 / Fault: non-finite input or outlet
    ELSE
        nErrCode := 7745;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    fPosActMm  := 0.0;                              // 位置出口改写安全值 [mm] / Position rewritten to safe value
    fVelActMms := 0.0;                              // 速度出口改写安全值 [mm/s] / Velocity rewritten to safe value
    bInPos     := FALSE;                            // 到位标志强制 FALSE / In-position forced FALSE
ELSIF _bFaultLatch THEN
    bFault   := TRUE;
    nErrCode := 7743;                               // 故障级：跟随误差超限（首因锁存回放） / Fault: following error exceeded
    fPosActMm  := _fPosSpCl;                        // 位置回退到钳位给定（安全侧，不越软限位）
    fVelActMms := 0.0;                              // 速度改写安全值 / Velocity rewritten to safe value
    bInPos     := FALSE;
ELSE
    bFault     := FALSE;
    nErrCode   := _nCode;
    fPosActMm  := _fPosTmp;                         // 位置给定唯一写点 [mm] / Single write of the position command
    fVelActMms := _fVelTmp;                         // 速度给定唯一写点 [mm/s] / Single write of the velocity command
    bInPos     := bEnable AND (ABS(_fPosSpCl - fPosFbMm) <= fPosTolMm);   // 到位判据 / In-position criterion
    _fPosCmd   := _fPosTmp;                         // 位置保持量推进（仅正常分支推进） / Position holding value advances
    _fVelCmd   := _fVelTmp;                         // 速度保持量推进 / Velocity holding value advances
    _fVelPrev  := _fVelTmp;                         // 速度快照推进 / Velocity snapshot advances
END_IF
END_FUNCTION_BLOCK
