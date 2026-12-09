(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CenterWinderCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（中心卷绕）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_CenterWinderCtrl
VAR_INPUT
    rLineSpeedSet : REAL;   // 设定线速度 m/min
    rTensionSet   : REAL;   // 设定张力 N
    rDiameter     : REAL;   // 当前卷径 m
    rTensionFb    : REAL;   // 张力实测 N
    rKp           : REAL;   // 张力环比例增益
    rKi           : REAL;   // 张力环积分增益
    rTorqueFf     : REAL;   // 惯量前馈转矩 N·m
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
    bReset        : BOOL;   // 积分复位
END_VAR
VAR_OUTPUT
    rTorqueCmd    : REAL;   // 转矩指令 N·m
    rRpmCmd       : REAL;   // 折算转速指令 rpm
    rIntegral     : REAL;   // 积分项当前值（供监视）
END_VAR
VAR
    rErr          : REAL;   // 张力误差 N
    rInteg        : REAL;   // 积分累加器
    rMaxInteg     : REAL;   // 积分限幅
END_VAR
    rTorqueCmd := 0.0;
    rRpmCmd := 0.0;
    rMaxInteg := rTensionSet * 2.0;
    IF bReset THEN
        rInteg := 0.0;
    END_IF;
    IF bEnable THEN
        rErr := rTensionSet - rTensionFb;
        // 中心卷绕张力靠转矩建立：T = F * d / 2
        rInteg := rInteg + rKi * rErr * rDt;
        // 积分限幅，防止卷径变化时积分饱和
        IF rInteg > rMaxInteg THEN
            rInteg := rMaxInteg;
        END_IF;
        IF rInteg < -rMaxInteg THEN
            rInteg := -rMaxInteg;
        END_IF;
        rIntegral := rInteg;
        // 转矩 = 比例项 + 积分项 + 惯量前馈
        rTorqueCmd := rKp * rErr + rInteg + rTorqueFf;
        // 折算转速：n = v / (pi * d) * 1000
        IF rDiameter > 0.0001 THEN
            rRpmCmd := rLineSpeedSet / (3.14159265 * rDiameter) * 1000.0;
        END_IF;
    ELSE
        rIntegral := rInteg;
    END_IF;
END_FUNCTION_BLOCK
