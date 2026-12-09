(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PumpAntiJam
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（水泵防卡死）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_PumpAntiJam
VAR_INPUT
    rRunHours     : REAL;   // 累计运行小时（由外部累计）
    rIntervalH    : REAL;   // 防卡死间隔小时（如 168=每周）
    rKickTimeS    : REAL;   // 点动时长 s
    rDt           : REAL;   // 采样周期 s
    bEnable       : BOOL;   // 使能
    bPumpRunning  : BOOL;   // 泵当前是否在运行
    bReset        : BOOL;   // 复位计时
END_VAR
VAR_OUTPUT
    bKickCmd      : BOOL;   // 点动指令
    rKickElapsed  : REAL;   // 点动已用时间 s
    bKickDone     : BOOL;   // 本轮点动是否完成
    rHoursToNext  : REAL;   // 距下次点动小时
END_VAR
VAR
    rT            : REAL;   // 点动计时
    bKicking      : BOOL;   // 点动中
    rSince        : REAL;   // 距上次点动小时
END_VAR
    IF bReset THEN
        rSince := 0.0;
        rT := 0.0;
        bKicking := FALSE;
        bKickDone := FALSE;
    END_IF;
    bKickCmd := FALSE;
    IF bEnable THEN
        // 泵未运行时累计静置时间
        IF NOT bPumpRunning THEN
            IF rDt > 0.0 THEN
                rSince := rSince + rDt / 3600.0;
            END_IF;
        END_IF;
        // 达到间隔触发点动
        IF (NOT bKicking) AND (NOT bKickDone) AND rSince >= rIntervalH THEN
            bKicking := TRUE;
            rT := 0.0;
        END_IF;
        // 点动执行
        IF bKicking THEN
            rT := rT + rDt;
            bKickCmd := TRUE;
            IF rT >= rKickTimeS THEN
                bKicking := FALSE;
                bKickDone := TRUE;
                rSince := 0.0;
            END_IF;
        END_IF;
        // 点动完成后需外部复位才允许下一轮
        IF bKickDone AND bPumpRunning THEN
            bKickDone := FALSE;
        END_IF;
    END_IF;
    rKickElapsed := rT;
    rHoursToNext := rIntervalH - rSince;
    IF rHoursToNext < 0.0 THEN
        rHoursToNext := 0.0;
    END_IF;
END_FUNCTION_BLOCK
