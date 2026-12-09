(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AntiCollisionBrakeDist
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 道莅自研 clean-room（防碰撞轨迹）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；起重与机器人；单位由调用方统一（长度 m 或 mm、角度 deg、角速度 rad/s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION FC_DL_AntiCollisionBrakeDist : REAL
VAR_INPUT
    rVel          : REAL;   // 当前速度 m/s
    rMaxDecel     : REAL;   // 最大制动减速度 m/s2
    rSafetyDist   : REAL;   // 安全余量 m
    rReactionTime : REAL;   // 响应延时 s
END_VAR
VAR_OUTPUT
    rBrakeDist    : REAL;   // 所需制动距离 m
    rTotalDist    : REAL;   // 含安全余量的总距离 m
    bValid        : BOOL;   // 参数是否有效
END_VAR
VAR
    rStop         : REAL;   // 纯制动距离
    rReact        : REAL;   // 响应期滑行距离
END_VAR
    rBrakeDist := 0.0;
    rTotalDist := 0.0;
    bValid := FALSE;
    // 参数非法时按安全侧返回一个大距离并标记无效
    IF rMaxDecel > 0.0001 AND rVel >= 0.0 THEN
        // 响应期按原速滑行
        rReact := rVel * rReactionTime;
        // 匀减速制动距离 v^2 / (2a)
        rStop := rVel * rVel / (2.0 * rMaxDecel);
        rBrakeDist := rStop;
        rTotalDist := rReact + rStop + rSafetyDist;
        bValid := TRUE;
    ELSE
        rTotalDist := 9999.0;
    END_IF;
END_FUNCTION
