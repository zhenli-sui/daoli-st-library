(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PitchAngleCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（变桨控制）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_PitchAngleCtrl
VAR_INPUT
    rPitchSet     : REAL;   // 桨距角设定 deg
    rPitchFb      : REAL;   // 桨距角实测 deg
    rPitchMin     : REAL;   // 最小桨距角 deg（通常 0）
    rPitchMax     : REAL;   // 最大桨距角 deg（通常 90）
    rRateUp       : REAL;   // 变桨速率上限 deg/s
    rRateDown     : REAL;   // 顺桨速率上限 deg/s（通常更快）
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rPitchCmd     : REAL;   // 桨距角指令 deg
    rRateCmd      : REAL;   // 当前变桨速率 deg/s
    bAtLimit      : BOOL;   // 是否到达限位
END_VAR
VAR
    rErr          : REAL;   // 角度误差
    rStep         : REAL;   // 本周期最大步长
END_VAR
    rPitchCmd := rPitchFb;
    rRateCmd := 0.0;
    bAtLimit := FALSE;
    IF bEnable THEN
        rErr := rPitchSet - rPitchFb;
        // 顺桨（增大桨距）用快速率，收桨用慢速率
        IF rErr > 0.0 THEN
            rStep := rRateUp * rDt;
        ELSE
            rStep := rRateDown * rDt;
        END_IF;
        // 步长不超过误差，避免过冲
        IF rErr > rStep THEN
            rErr := rStep;
        END_IF;
        IF rErr < -rStep THEN
            rErr := -rStep;
        END_IF;
        rPitchCmd := rPitchFb + rErr;
        // 限位保护
        IF rPitchCmd >= rPitchMax THEN
            rPitchCmd := rPitchMax;
            bAtLimit := TRUE;
        END_IF;
        IF rPitchCmd <= rPitchMin THEN
            rPitchCmd := rPitchMin;
            bAtLimit := TRUE;
        END_IF;
        // 速率折算（供监视）
        IF rDt > 0.0001 THEN
            rRateCmd := (rPitchCmd - rPitchFb) / rDt;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
