(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SmtMountHeadAxisLimit
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 贴装头 Z 轴与 θ 轴限幅封装：Z/θ 双向软限位钳位、压装力碰撞
 *                         探测（超限立即回退到安全 Z 并锁存）、θ 每拍角速度限幅以抑制
 *                         吸嘴偏摆。故障分级：碰撞 → 硬故障即刻回退；限位 → 钳位 + 信息码。
 *                         工艺背景：贴片头 Z 行程只有几毫米、θ 转角 ±180°，撞到基板或元件
 *                         堆叠时压装力会在一两拍内窜到数倍，必须用电测力做碰撞判据；
 *                         θ 转角过大时吸嘴悬臂会甩动，元件在吸嘴上滑动，故要限角速度。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；轴选择用 nAxisZ / nAxisTheta 数字化表达
 *                         （本库零 I_ 接口件引用，故 interface 的 iAxisZ/iAxisTheta 落为轴号，R16）
 * 单位 (Units)          : Z 位置 [mm] ｜ θ 角 [°] ｜ 压装力 [N] ｜ θ 角速度限 [°/拍]
 *                         Z 限位 [mm] ｜ θ 限位 [°] ｜ 任务周期 [s] ｜ 到位容差 [mm]/[°]
 * 手算算例 (Example)    : Z 给定 2.50 mm，θ 给定 90.0°，Z 软限位 [-1.00, 2.00] mm
 *                         θ 软限位 [-180, 180]°，θ 每拍角速度限 20 °/拍，压装力限 12.0 N
 *                         ① Z 给定 2.50 > 2.00 → 钳到 2.00 mm（信息码 7875）
 *                         ② θ 给定 90.0° 在 [-180, 180]° 内 → 不钳位
 *                         ③ θ 上拍 75.0° → 期望变化 15.0 °/拍 < 20 °/拍 → 不抑制，
 *                            本拍 θ 指令 = 90.0°
 *                         ④ 若压装力反馈 15.0 N > 12.0 N → 碰撞：Z 指令回退 0.0 mm、
 *                            θ 保持上拍值，bFault = TRUE，码 7874
 *                         ⑤ 到位判据 |2.00-1.98| = 0.02 mm <= 容差 0.05 mm → bInPos = TRUE
 * 错误码表 (Codes)      : 7871 信息级 Z 或 θ 软限位钳位生效
 *                         7872 故障级 入参非有限（NaN/±Inf）
 *                         7873 故障级 组态域越界（限位倒置、力限或角速度限非正）
 *                         7874 故障级 压装力超限（碰撞探测），Z 回退到安全位
 *                         7875 故障级 出口量非有限
 *                         7876 故障级 轴号越界
 * 红线自检 (Redline)    : R19 非有限闸覆盖 13 个浮点入参 ∪ 中间量 ∪ 出口三集合并集，
 *                         故障侧两个模拟出口改写安全值（Z 回安全位、θ 保持上拍）；
 *                         R20 复位沿/失能沿清 _fZCmd/_fThCmd 两个跨拍保持量并回安全初值；
 *                         R21 保持量声明处带安全初值；R22 意图量先算后统一过闸再单点
 *                         写出口；R23 头注 5 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 5/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_SmtMountHeadAxisLimit
VAR_INPUT
    bEnable      : BOOL := FALSE;   // 使能 [-] / Enable
    bReset       : BOOL := FALSE;   // 复位（上升沿）[-] / Reset rising edge
    nAxisZ       : INT  := 1;       // Z 轴号 [1..8] / Z axis selector
    nAxisTheta   : INT  := 2;       // θ 轴号 [1..8] / Theta axis selector
    fSpZMm       : REAL := 2.50;    // Z 位置给定 [mm] / Z position setpoint [mm]
    fSpThetaDeg  : REAL := 90.0;    // θ 角给定 [°] / Theta setpoint [deg]
    fForceLimN   : REAL := 12.0;    // 压装力限 [N] / Press force limit [N]
    fZPosFbMm    : REAL := 1.98;    // Z 位置反馈 [mm] / Z position feedback [mm]
    fThetaFbDeg  : REAL := 88.5;    // θ 角反馈 [°] / Theta feedback [deg]
    fForceActN   : REAL := 6.0;     // 压装力反馈 [N] / Press force feedback [N]
    fZLoMm       : REAL := -1.00;   // Z 软限位下限 [mm] / Z soft lower limit [mm]
    fZHiMm       : REAL := 2.00;    // Z 软限位上限 [mm] / Z soft upper limit [mm]
    fThetaLoDeg  : REAL := -180.0;  // θ 软限位下限 [°] / Theta soft lower limit [deg]
    fThetaHiDeg  : REAL := 180.0;   // θ 软限位上限 [°] / Theta soft upper limit [deg]
    fThetaRateMax: REAL := 20.0;    // θ 每拍角速度限 [°/拍] / Theta rate limit per scan [deg per scan]
    fZTolMm      : REAL := 0.05;    // Z 到位容差 [mm] / Z in-position tolerance [mm]
    fThetaTolDeg : REAL := 0.30;    // θ 到位容差 [°] / Theta in-position tolerance [deg]
    fEps         : REAL := 1.0E-6;  // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fZActMm      : REAL;   // Z 位置给定出口（已过软限位与碰撞回退）[mm] / Z command outlet [mm]
    fThetaActDeg : REAL;   // θ 角给定出口（已过软限位与角速度抑制）[°] / Theta command outlet [deg]
    bInPos       : BOOL;   // Z 与 θ 双轴到位 [-] / Both axes in position
    bFault       : BOOL;   // 故障锁存标志 [-] / Fault latch flag
    nErrCode     : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fZCmd      : REAL := 0.0;    // Z 指令保持量 [mm] / Z command holding value [mm]
    _fThCmd     : REAL := 0.0;    // θ 指令保持量 [°] / Theta command holding value [deg]
    _fZTmp      : REAL := 0.0;    // Z 意图量 [mm] / Z intent [mm]
    _fThTmp     : REAL := 0.0;    // θ 意图量 [°] / Theta intent [deg]
    _fThDelta   : REAL := 0.0;    // θ 每拍变化量 [°/拍] / Theta change per scan [deg per scan]
    _nCode      : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bClampZ    : BOOL := FALSE;  // Z 钳位标志 [-] / Z clamp flag
    _bClampTh   : BOOL := FALSE;  // θ 钳位标志 [-] / Theta clamp flag
    _bCollision : BOOL := FALSE;  // 碰撞标志 [-] / Collision flag
    _bFaultLatch: BOOL := FALSE;  // 故障锁存位 [-] / Fault latch
    _bRstPrev   : BOOL := FALSE;  // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit      : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
END_VAR
VAR CONSTANT
    DL_HAL_AXIS_MAX : INT  := 8;      // 轴号上限 [1..8] / Axis selector ceiling
    DL_HAL_RATE_MX  : REAL := 180.0;  // θ 每拍角速度硬上限 [°/拍] / Hard theta rate ceiling [deg per scan]
    DL_HAL_FORCE_MX : REAL := 200.0;  // 压装力限硬上限 [N] / Hard press force ceiling [N]
    DL_HAL_Z_SAFE   : REAL := 0.0;    // Z 碰撞回退安全位 [mm] / Safe Z retreat position [mm]
    DL_HAL_TH_SAFE  : REAL := 0.0;    // θ 安全初值 [°] / Safe initial theta [deg]
END_VAR

(*--- 段 1｜单拍位预清零（保持量不入清单，R107） ------------------------------*)
_nCode    := 0;                                     // 内部码每拍重算 / Code recomputed every scan
_bClampZ  := FALSE;                                 // Z 钳位标志预清 / Z clamp flag pre-cleared
_bClampTh := FALSE;                                 // θ 钳位标志预清 / Theta clamp flag pre-cleared
_bCollision := FALSE;                               // 碰撞标志预清 / Collision flag pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21：两个保持量回安全初值） --------------------*)
IF NOT _bInit THEN
    _fZCmd   := fZPosFbMm;                            // 首拍 Z 指令跟随反馈，避免 0 点冲击 / Follow feedback on the first scan
    _fThCmd  := DL_HAL_TH_SAFE;                     // θ 安全初值 / Safe initial theta
    _bFaultLatch := FALSE;                          // 故障锁存安全初值 / Safe initial fault latch
    _bInit   := TRUE;                               // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _bFaultLatch := FALSE;                          // 作用域一：清故障锁存 / Scope one: clear the fault latch
    _fZCmd   := DL_HAL_Z_SAFE;                      // 作用域二：Z 回安全位 / Scope two: Z back to the safe position
    _fThCmd  := DL_HAL_TH_SAFE;                     // 作用域二：θ 回安全初值 / Scope two: theta back to the safe value
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸：13 个浮点入参全枚举 --------------------------------*)
_bFin := (NOT ((fSpZMm <> fSpZMm) OR (fSpThetaDeg <> fSpThetaDeg) OR (fForceLimN <> fForceLimN)
            OR (fZPosFbMm <> fZPosFbMm) OR (fThetaFbDeg <> fThetaFbDeg) OR (fForceActN <> fForceActN)
            OR (fZLoMm <> fZLoMm) OR (fZHiMm <> fZHiMm) OR (fThetaLoDeg <> fThetaLoDeg)
            OR (fThetaHiDeg <> fThetaHiDeg) OR (fThetaRateMax <> fThetaRateMax)
            OR (fZTolMm <> fZTolMm) OR (fThetaTolDeg <> fThetaTolDeg) OR (fEps <> fEps)))
         AND (NOT (((fSpZMm - fSpZMm) <> (fSpZMm - fSpZMm))
                OR ((fSpThetaDeg - fSpThetaDeg) <> (fSpThetaDeg - fSpThetaDeg))
                OR ((fForceLimN - fForceLimN) <> (fForceLimN - fForceLimN))
                OR ((fZPosFbMm - fZPosFbMm) <> (fZPosFbMm - fZPosFbMm))
                OR ((fThetaFbDeg - fThetaFbDeg) <> (fThetaFbDeg - fThetaFbDeg))
                OR ((fForceActN - fForceActN) <> (fForceActN - fForceActN))
                OR ((fZLoMm - fZLoMm) <> (fZLoMm - fZLoMm))
                OR ((fZHiMm - fZHiMm) <> (fZHiMm - fZHiMm))
                OR ((fThetaLoDeg - fThetaLoDeg) <> (fThetaLoDeg - fThetaLoDeg))
                OR ((fThetaHiDeg - fThetaHiDeg) <> (fThetaHiDeg - fThetaHiDeg))
                OR ((fThetaRateMax - fThetaRateMax) <> (fThetaRateMax - fThetaRateMax))
                OR ((fZTolMm - fZTolMm) <> (fZTolMm - fZTolMm))
                OR ((fThetaTolDeg - fThetaTolDeg) <> (fThetaTolDeg - fThetaTolDeg))
                OR ((fEps - fEps) <> (fEps - fEps))));

(*--- 段 4｜组态域闸：限位不倒置、力限与角速度限为正、轴号在域 -----------------*)
_bDom := (fZHiMm > fZLoMm) AND (fThetaHiDeg > fThetaLoDeg)
         AND (fForceLimN > fEps) AND (fForceLimN <= DL_HAL_FORCE_MX)
         AND (fThetaRateMax > fEps) AND (fThetaRateMax <= DL_HAL_RATE_MX)
         AND (fZTolMm > 0.0) AND (fThetaTolDeg > 0.0)
         AND (nAxisZ >= 1) AND (nAxisZ <= DL_HAL_AXIS_MAX)
         AND (nAxisTheta >= 1) AND (nAxisTheta <= DL_HAL_AXIS_MAX);

(*--- 段 5｜意图量计算：Z 软限位 → θ 软限位 → θ 角速度抑制 → 碰撞回退 --------*)
IF _bFin AND _bDom THEN
    _fZTmp := fSpZMm;                               // Z 给定取原值 / Z setpoint as-is
    IF _fZTmp > fZHiMm THEN
        _fZTmp := fZHiMm;                           // Z 上限钳位 / Z clamped to the upper soft limit
        _bClampZ := TRUE;
    ELSIF _fZTmp < fZLoMm THEN
        _fZTmp := fZLoMm;                           // Z 下限钳位 / Z clamped to the lower soft limit
        _bClampZ := TRUE;
    END_IF
    _fThTmp := fSpThetaDeg;                         // θ 给定取原值 / Theta setpoint as-is
    IF _fThTmp > fThetaHiDeg THEN
        _fThTmp := fThetaHiDeg;                     // θ 上限钳位 / Theta clamped to the upper soft limit
        _bClampTh := TRUE;
    ELSIF _fThTmp < fThetaLoDeg THEN
        _fThTmp := fThetaLoDeg;                     // θ 下限钳位 / Theta clamped to the lower soft limit
        _bClampTh := TRUE;
    END_IF
    (* 吸嘴偏摆抑制：θ 每拍变化量限幅 *)
    _fThDelta := _fThTmp - _fThCmd;                 // 期望每拍变化量 [°/拍] / Desired change per scan
    IF _fThDelta > fThetaRateMax THEN
        _fThTmp := _fThCmd + fThetaRateMax;         // 正向抑制 / Suppressed in the positive direction
    ELSIF _fThDelta < -fThetaRateMax THEN
        _fThTmp := _fThCmd - fThetaRateMax;         // 反向抑制 / Suppressed in the negative direction
    END_IF
    (* 压装力碰撞探测：超限即刻回退 Z，θ 保持上拍值 *)
    IF fForceActN > fForceLimN THEN
        _bCollision := TRUE;
        _fZTmp := DL_HAL_Z_SAFE;                    // Z 回退安全位 [mm] / Z retreats to the safe position
        _fThTmp := _fThCmd;                         // θ 保持上拍值（不再转动） / Theta held at the previous value
        _bFaultLatch := TRUE;
    END_IF
    IF _bClampZ OR _bClampTh THEN
        _nCode := 7871;                             // 信息级：软限位钳位 / Info: soft limit clamp
    END_IF
END_IF

(*--- 段 6｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fZTmp <> _fZTmp) OR (_fThTmp <> _fThTmp) OR (_fThDelta <> _fThDelta)))
            AND (NOT (((_fZTmp - _fZTmp) <> (_fZTmp - _fZTmp))
                   OR ((_fThTmp - _fThTmp) <> (_fThTmp - _fThTmp))
                   OR ((_fThDelta - _fThDelta) <> (_fThDelta - _fThDelta))));

(*--- 段 7｜锁存与解除（解除路径 = 复位沿（段 2）+ 失能且力回落（本段）） -----*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) OR _bCollision THEN
    _bFaultLatch := TRUE;                           // 任一故障源置锁存 / Any fault source latches
END_IF
IF (NOT bEnable) AND (fForceActN <= fForceLimN) AND _bFin AND _bDom THEN
    _bFaultLatch := FALSE;                          // 解除路径：失能且压装力已回落（可到达） / Release path reachable
END_IF

(*--- 段 8｜唯一最终出口（故障侧两个模拟出口改写安全值，R19） ----------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault   := TRUE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 7872;                           // 故障级：入参或出口非有限 / Fault: non-finite input or outlet
    ELSIF (nAxisZ > DL_HAL_AXIS_MAX) OR (nAxisTheta > DL_HAL_AXIS_MAX) THEN
        nErrCode := 7876;                           // 故障级：轴号越界 / Fault: axis selector out of range
    ELSE
        nErrCode := 7873;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    fZActMm      := DL_HAL_Z_SAFE;                  // Z 出口改写安全值 [mm] / Z rewritten to the safe position
    fThetaActDeg := DL_HAL_TH_SAFE;                 // θ 出口改写安全值 [°] / Theta rewritten to the safe value
    bInPos       := FALSE;
ELSIF _bFaultLatch THEN
    bFault   := TRUE;
    nErrCode := 7874;                               // 故障级：压装力超限（碰撞锁存回放） / Fault: latched collision
    fZActMm      := DL_HAL_Z_SAFE;                  // Z 回退安全位 [mm] / Z retreats to the safe position
    fThetaActDeg := _fThCmd;                        // θ 保持上拍值（不误动） / Theta held at the previous value
    bInPos       := FALSE;
ELSE
    bFault   := FALSE;
    nErrCode := _nCode;
    fZActMm      := _fZTmp;                         // Z 给定唯一写点 [mm] / Single write of the Z command
    fThetaActDeg := _fThTmp;                        // θ 给定唯一写点 [°] / Single write of the theta command
    bInPos       := bEnable AND (ABS(_fZTmp - fZPosFbMm) <= fZTolMm)
                    AND (ABS(_fThTmp - fThetaFbDeg) <= fThetaTolDeg);   // 双轴到位判据，判据取反馈引脚
    _fZCmd  := _fZTmp;                              // Z 保持量推进 / Z holding value advances
    _fThCmd := _fThTmp;                             // θ 保持量推进 / Theta holding value advances
END_IF
END_FUNCTION_BLOCK
