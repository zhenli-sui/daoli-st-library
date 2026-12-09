(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DaylightHarvest
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（恒照度）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_DaylightHarvest
VAR_INPUT
    rLuxMeas      : REAL;   // 室内照度实测 lux
    rLuxSet       : REAL;   // 目标照度 lux
    rDimLevel     : REAL;   // 当前调光输出 %（0..100）
    rMinDim       : REAL;   // 最小调光输出 %
    rMaxDim       : REAL;   // 最大调光输出 %
    rGain         : REAL;   // 调节增益（%每 lux 偏差）
    rDeadband     : REAL;   // 死区 lux
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rDimCmd       : REAL;   // 调光输出指令 %
    bAtMin        : BOOL;   // 是否已降到最小（需开灯）
    bAtMax        : BOOL;   // 是否已升到最大（仍偏暗）
    rLuxErr       : REAL;   // 照度偏差 lux
END_VAR
VAR
    rStep         : REAL;   // 本周期调整量
END_VAR
    rDimCmd := rDimLevel;
    bAtMin := FALSE;
    bAtMax := FALSE;
    rLuxErr := rLuxSet - rLuxMeas;
    IF bEnable THEN
        // 死区内不动作，避免频繁调光
        IF rLuxErr > rDeadband OR rLuxErr < -rDeadband THEN
            // 照度不足则提高调光输出
            rStep := rGain * rLuxErr * rDt;
            rDimCmd := rDimLevel + rStep;
        END_IF;
        // 输出限幅
        IF rDimCmd >= rMaxDim THEN
            rDimCmd := rMaxDim;
            bAtMax := TRUE;
        END_IF;
        IF rDimCmd <= rMinDim THEN
            rDimCmd := rMinDim;
            bAtMin := TRUE;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
