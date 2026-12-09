(*==============================================================================
 * 组件名称 (Component)  : FB_DL_YawAlignCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（偏航对风）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_YawAlignCtrl
VAR_INPUT
    rWindDir      : REAL;   // 风向角实测 deg（0..360）
    rNacelleDir   : REAL;   // 机舱朝向角 deg（0..360）
    rDeadband     : REAL;   // 对风死区 deg（小于此不动作，避免频繁偏航）
    rRateDegS     : REAL;   // 偏航速率 deg/s
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rYawCmd       : REAL;   // 机舱朝向指令 deg（0..360）
    rErrDeg       : REAL;   // 归一化后的对风误差 deg（-180..180）
    bYawing       : BOOL;   // 是否正在偏航
END_VAR
VAR
    rErr          : REAL;   // 原始误差
    rStep         : REAL;   // 本周期步长
END_VAR
    rYawCmd := rNacelleDir;
    bYawing := FALSE;
    // 原始误差
    rErr := rWindDir - rNacelleDir;
    // 归一化到 -180..180，走最短路径
    IF rErr > 180.0 THEN
        rErr := rErr - 360.0;
    END_IF;
    IF rErr < -180.0 THEN
        rErr := rErr + 360.0;
    END_IF;
    rErrDeg := rErr;
    IF bEnable THEN
        // 死区内不动作
        IF rErr > rDeadband THEN
            rStep := rRateDegS * rDt;
            IF rErr > rStep THEN
                rErr := rStep;
            END_IF;
            rYawCmd := rNacelleDir + rErr;
            bYawing := TRUE;
        ELSIF rErr < -rDeadband THEN
            rStep := rRateDegS * rDt;
            IF -rErr > rStep THEN
                rErr := -rStep;
            END_IF;
            rYawCmd := rNacelleDir + rErr;
            bYawing := TRUE;
        END_IF;
        // 角度回绕到 0..360
        IF rYawCmd >= 360.0 THEN
            rYawCmd := rYawCmd - 360.0;
        END_IF;
        IF rYawCmd < 0.0 THEN
            rYawCmd := rYawCmd + 360.0;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
