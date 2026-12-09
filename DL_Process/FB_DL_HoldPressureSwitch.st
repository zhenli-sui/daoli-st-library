(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HoldPressureSwitch
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（保压切换）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；注塑/挤出；单位由调用方统一（速度 mm/s、压力 bar、位置 mm、时间 s、温度 degC）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_HoldPressureSwitch
VAR_INPUT
    rPosFb       : REAL;   // 螺杆位置实测 mm
    rPosSwitch   : REAL;   // 切换位置（保压触发点）mm
    rPressFb     : REAL;   // 压力实测 bar
    rPressInject : REAL;   // 注射压力设定 bar
    rPressHold   : REAL;   // 保压压力设定 bar
    rHoldTime    : REAL;   // 保压时间 s
    rDt          : REAL;   // 控制周期 s
    bEnable      : BOOL;   // 使能
    bReset       : BOOL;   // 复位（回到注射段）
END_VAR
VAR_OUTPUT
    rPressSet    : REAL;   // 当前压力设定 bar
    bInHold      : BOOL;   // 是否处于保压段
    bHoldDone    : BOOL;   // 保压是否完成
    rHoldElapsed : REAL;   // 保压已用时间 s
END_VAR
VAR
    rElapsed     : REAL;   // 保压计时累加器
    bHold        : BOOL;   // 保压状态
END_VAR
    IF bReset THEN
        bHold := FALSE;
        rElapsed := 0.0;
    END_IF;
    bHoldDone := FALSE;
    IF bEnable THEN
        // 位置到达切换点或压力已达标，转入保压
        IF NOT bHold THEN
            IF rPosFb >= rPosSwitch OR rPressFb >= rPressInject THEN
                bHold := TRUE;
                rElapsed := 0.0;
            END_IF;
        END_IF;
        // 保压段计时
        IF bHold THEN
            rElapsed := rElapsed + rDt;
            IF rElapsed >= rHoldTime THEN
                bHoldDone := TRUE;
            END_IF;
        END_IF;
        // 压力设定按段切换
        IF bHold THEN
            rPressSet := rPressHold;
        ELSE
            rPressSet := rPressInject;
        END_IF;
    ELSE
        rPressSet := 0.0;
    END_IF;
    bInHold := bHold;
    rHoldElapsed := rElapsed;
END_FUNCTION_BLOCK
