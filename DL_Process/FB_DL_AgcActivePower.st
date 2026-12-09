(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AgcActivePower
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（有功调节）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AgcActivePower
VAR_INPUT
    rSetKw        : REAL;   // 调度有功指令 kW
    rMeasKw       : REAL;   // 实测有功 kW
    rRampKwS      : REAL;   // 爬坡速率 kW/s
    rPmax         : REAL;   // 最大有功 kW
    rPmin         : REAL;   // 最小有功 kW
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
    bReset        : BOOL;   // 复位
END_VAR
VAR_OUTPUT
    rCmdKw        : REAL;   // 有功指令 kW（已爬坡限幅）
    rErrKw        : REAL;   // 功率误差 kW
    bRampDone     : BOOL;   // 爬坡是否到位
    bLimited      : BOOL;   // 是否被上下限钳位
END_VAR
VAR
    rStep         : REAL;   // 本周期最大爬坡量
    rPrevCmd      : REAL;   // 上周期指令
    bInit         : BOOL;   // 首次扫描
END_VAR
    IF bReset THEN
        bInit := FALSE;
    END_IF;
    IF NOT bInit THEN
        rPrevCmd := rMeasKw;
        bInit := TRUE;
    END_IF;
    bRampDone := FALSE;
    bLimited := FALSE;
    rErrKw := rSetKw - rMeasKw;
    IF bEnable THEN
        rStep := rRampKwS * rDt;
        rCmdKw := rPrevCmd;
        // 目标先做上下限钳位
        IF rSetKw > rPmax THEN
            rCmdKw := rPmax;
            bLimited := TRUE;
        ELSIF rSetKw < rPmin THEN
            rCmdKw := rPmin;
            bLimited := TRUE;
        ELSE
            // 爬坡逼近目标
            IF rSetKw - rPrevCmd > rStep THEN
                rCmdKw := rPrevCmd + rStep;
            ELSIF rPrevCmd - rSetKw > rStep THEN
                rCmdKw := rPrevCmd - rStep;
            ELSE
                rCmdKw := rSetKw;
                bRampDone := TRUE;
            END_IF;
        END_IF;
        rPrevCmd := rCmdKw;
    ELSE
        rCmdKw := rPrevCmd;
    END_IF;
END_FUNCTION_BLOCK
