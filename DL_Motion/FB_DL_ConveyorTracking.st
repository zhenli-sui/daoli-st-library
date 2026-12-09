(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ConveyorTracking
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（传送带追踪）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；起重与机器人；单位由调用方统一（长度 m 或 mm、角度 deg、角速度 rad/s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_ConveyorTracking
VAR_INPUT
    rObjectPos    : REAL;   // 目标物在传送带上的位置 mm
    rConveyorVel  : REAL;   // 传送带速度 mm/s
    rRobotPos     : REAL;   // 机器人当前追踪位置 mm
    rMaxSpeed     : REAL;   // 机器人最大追踪速度 mm/s
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
    bLatch        : BOOL;   // 锁存目标（触发后开始追踪）
END_VAR
VAR_OUTPUT
    rRobotCmd     : REAL;   // 机器人位置指令 mm
    rSpeedCmd     : REAL;   // 机器人速度指令 mm/s
    bInWindow     : BOOL;   // 是否进入同步窗口
    bLost         : BOOL;   // 目标是否已跑出追踪范围
END_VAR
VAR
    rTarget       : REAL;   // 目标当前位置（随传送带移动）
    rErr          : REAL;   // 位置误差
    bTrack        : BOOL;   // 追踪状态
    rStep         : REAL;   // 本周期步长
END_VAR
    bInWindow := FALSE;
    bLost := FALSE;
    // 锁存目标后开始追踪
    IF bLatch AND NOT bTrack THEN
        bTrack := TRUE;
        rTarget := rObjectPos;
    END_IF;
    IF bEnable AND bTrack THEN
        // 目标随传送带移动
        rTarget := rTarget + rConveyorVel * rDt;
        rErr := rTarget - rRobotPos;
        // 位置误差在 0.5 mm 内视为同步
        IF rErr < 0.5 AND rErr > -0.5 THEN
            bInWindow := TRUE;
        END_IF;
        // 追踪速度不超过上限
        IF rErr > 0.0 THEN
            IF rErr > rMaxSpeed * rDt THEN
                rStep := rMaxSpeed * rDt;
            ELSE
                rStep := rErr;
            END_IF;
        ELSE
            IF -rErr > rMaxSpeed * rDt THEN
                rStep := -rMaxSpeed * rDt;
            ELSE
                rStep := rErr;
            END_IF;
        END_IF;
        rRobotCmd := rRobotPos + rStep;
        // 速度折算
        IF rDt > 0.0001 THEN
            rSpeedCmd := rStep / rDt;
        ELSE
            rSpeedCmd := 0.0;
        END_IF;
        // 目标超出追踪范围判丢失（误差超过 5 倍最大速度周期步长）
        IF rErr > rMaxSpeed * rDt * 5.0 THEN
            bLost := TRUE;
            bTrack := FALSE;
        END_IF;
    ELSE
        rRobotCmd := rRobotPos;
        rSpeedCmd := 0.0;
    END_IF;
END_FUNCTION_BLOCK
