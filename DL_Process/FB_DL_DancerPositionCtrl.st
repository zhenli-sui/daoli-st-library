(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DancerPositionCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（摆辊控制）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_DancerPositionCtrl
VAR_INPUT
    rPosSet      : REAL;   // 摆辊目标位置 %（0=最低，100=最高）
    rPosFb       : REAL;   // 摆辊实测位置 %
    rLineSpeed   : REAL;   // 当前线速度 m/min
    rKp          : REAL;   // 比例增益（%位置误差 -> m/min）
    rDeadband    : REAL;   // 死区 %（抑制小幅抖动）
    rMaxTrimPct  : REAL;   // 最大修正百分比
    bEnable      : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rSpeedCmd    : REAL;   // 修正后线速度指令 m/min
    rTrim        : REAL;   // 线速度修正量 m/min
    bInDeadband  : BOOL;   // 是否处于死区内
END_VAR
VAR
    rErr         : REAL;   // 位置误差 %
    rMaxTrim     : REAL;   // 最大修正量 m/min
END_VAR
    rSpeedCmd := rLineSpeed;
    rTrim := 0.0;
    bInDeadband := FALSE;
    rMaxTrim := rLineSpeed * rMaxTrimPct / 100.0;
    IF bEnable THEN
        rErr := rPosSet - rPosFb;
        // 绝对值与死区比较（ST 无 ABS 依赖时用分支）
        IF rErr < 0.0 THEN
            IF -rErr <= rDeadband THEN
                bInDeadband := TRUE;
                rErr := 0.0;
            END_IF;
        ELSE
            IF rErr <= rDeadband THEN
                bInDeadband := TRUE;
                rErr := 0.0;
            END_IF;
        END_IF;
        // 摆辊位置偏低（rErr>0）说明张力偏大，需提速放卷
        rTrim := rKp * rErr;
        // 修正量限幅
        IF rTrim > rMaxTrim THEN
            rTrim := rMaxTrim;
        END_IF;
        IF rTrim < -rMaxTrim THEN
            rTrim := -rMaxTrim;
        END_IF;
        rSpeedCmd := rLineSpeed + rTrim;
    END_IF;
END_FUNCTION_BLOCK
