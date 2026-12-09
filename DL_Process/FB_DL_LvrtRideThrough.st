(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LvrtRideThrough
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（低电压穿越）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_LvrtRideThrough
VAR_INPUT
    rVoltPu       : REAL;   // 并网点电压 pu
    rVoltThresh   : REAL;   // LVRT 触发阈值 pu（如 0.9）
    rVoltRecover  : REAL;   // 恢复阈值 pu（如 0.95）
    rMinRideTime  : REAL;   // 最短支撑时间 s
    rMaxRideTime  : REAL;   // 最长支撑时间 s（超时脱网）
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
    bReset        : BOOL;   // 复位
END_VAR
VAR_OUTPUT
    bRiding       : BOOL;   // 是否处于穿越支撑中
    bTrip         : BOOL;   // 是否应脱网
    rRideElapsed  : REAL;   // 已支撑时间 s
    iState        : DINT;   // 状态（0=正常，1=穿越中，2=恢复中，3=脱网）
END_VAR
VAR
    rT            : REAL;   // 支撑计时
    bRide         : BOOL;   // 穿越状态
END_VAR
    IF bReset THEN
        rT := 0.0;
        bRide := FALSE;
        bTrip := FALSE;
    END_IF;
    IF bEnable THEN
        IF NOT bRide THEN
            // 电压跌破阈值进入穿越
            IF rVoltPu < rVoltThresh THEN
                bRide := TRUE;
                rT := 0.0;
                bTrip := FALSE;
            END_IF;
        ELSE
            rT := rT + rDt;
            // 超过最长支撑时间仍未恢复则脱网
            IF rT > rMaxRideTime THEN
                bTrip := TRUE;
            END_IF;
            // 电压恢复到恢复阈值以上且满足最短支撑时间则退出穿越
            IF rVoltPu >= rVoltRecover AND rT >= rMinRideTime THEN
                bRide := FALSE;
            END_IF;
        END_IF;
    END_IF;
    bRiding := bRide;
    rRideElapsed := rT;
    // 状态编码
    IF bTrip THEN
        iState := 3;
    ELSIF bRide THEN
        iState := 1;
    ELSIF rVoltPu >= rVoltRecover THEN
        iState := 0;
    ELSE
        iState := 2;
    END_IF;
END_FUNCTION_BLOCK
