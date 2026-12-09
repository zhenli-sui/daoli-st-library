(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReelDiameterCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 道莅自研 clean-room（卷径计算）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION FC_DL_ReelDiameterCalc : REAL
VAR_INPUT
    rLineSpeed  : REAL;   // 当前线速度 m/min
    rAngularRpm : REAL;   // 当前卷辊角速度 rpm
    rMinDiam    : REAL;   // 最小卷径（空卷芯）m
    rMaxDiam    : REAL;   // 最大卷径（满卷）m
END_VAR
VAR_OUTPUT
    rDiameter   : REAL;   // 计算卷径 m
    bValid      : BOOL;   // 结果是否可信
END_VAR
VAR
    rOmega      : REAL;   // 角速度 rad/s
    rRaw        : REAL;   // 未限幅的原始卷径
END_VAR
    bValid := FALSE;
    rDiameter := rMinDiam;
    // 角速度换算：rpm -> rad/s
    rOmega := rAngularRpm * 0.104719755;
    // 线速度换算：m/min -> m/s
    // 线速度与角速度之比即卷径（v = omega * r，d = 2r）
    IF rOmega > 0.0001 AND rLineSpeed > 0.0 THEN
        rRaw := (rLineSpeed / 60.0) / rOmega * 2.0;
        // 限幅到工艺允许的卷径区间
        IF rRaw < rMinDiam THEN
            rRaw := rMinDiam;
        END_IF;
        IF rRaw > rMaxDiam THEN
            rRaw := rMaxDiam;
        END_IF;
        rDiameter := rRaw;
        bValid := TRUE;
    END_IF;
END_FUNCTION
