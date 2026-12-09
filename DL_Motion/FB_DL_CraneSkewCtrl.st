(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CraneSkewCtrl
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（偏斜抑制）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；起重与机器人；单位由调用方统一（长度 m 或 mm、角度 deg、角速度 rad/s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_CraneSkewCtrl
VAR_INPUT
    rSkewAngle    : REAL;   // 桥架偏斜角实测 deg
    rSkewRate     : REAL;   // 偏斜角速度 deg/s
    rKp           : REAL;   // 比例增益
    rKd           : REAL;   // 微分增益
    rMaxTrim      : REAL;   // 单侧速度修正上限 %
    rDeadband     : REAL;   // 死区 deg
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rTrimLeftPct  : REAL;   // 左侧电机速度修正 %
    rTrimRightPct : REAL;   // 右侧电机速度修正 %
    bInDeadband   : BOOL;   // 是否在死区内
END_VAR
VAR
    rErr          : REAL;   // 死区处理后的偏差
END_VAR
    rTrimLeftPct := 0.0;
    rTrimRightPct := 0.0;
    bInDeadband := FALSE;
    rErr := rSkewAngle;
    // 死区处理
    IF rErr < 0.0 THEN
        IF -rErr <= rDeadband THEN
            rErr := 0.0;
            bInDeadband := TRUE;
        END_IF;
    ELSE
        IF rErr <= rDeadband THEN
            rErr := 0.0;
            bInDeadband := TRUE;
        END_IF;
    END_IF;
    IF bEnable THEN
        // 偏斜为正说明左侧超前：左侧减速、右侧加速
        rTrimLeftPct := -(rKp * rErr + rKd * rSkewRate);
        rTrimRightPct := rKp * rErr + rKd * rSkewRate;
        // 两侧修正限幅
        IF rTrimLeftPct > rMaxTrim THEN
            rTrimLeftPct := rMaxTrim;
        END_IF;
        IF rTrimLeftPct < -rMaxTrim THEN
            rTrimLeftPct := -rMaxTrim;
        END_IF;
        IF rTrimRightPct > rMaxTrim THEN
            rTrimRightPct := rMaxTrim;
        END_IF;
        IF rTrimRightPct < -rMaxTrim THEN
            rTrimRightPct := -rMaxTrim;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
