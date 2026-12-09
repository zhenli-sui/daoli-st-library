(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AvcReactivePower
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（无功调节）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AvcReactivePower
VAR_INPUT
    rVoltSet      : REAL;   // 电压设定 pu
    rVoltMeas     : REAL;   // 电压实测 pu
    rQset         : REAL;   // 无功指令 kvar（调度直控时用）
    rQmax         : REAL;   // 最大无功 kvar
    rQmin         : REAL;   // 最小无功 kvar
    rDroop        : REAL;   // 下垂系数 pu/kvar（电压偏差 -> 无功）
    rRampQ        : REAL;   // 无功爬坡 kvar/s
    rDt           : REAL;   // 控制周期 s
    bVoltMode     : BOOL;   // TRUE=电压闭环；FALSE=无功直控
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rQcmd         : REAL;   // 无功指令 kvar
    rVoltErr      : REAL;   // 电压误差 pu
    bLimited      : BOOL;   // 是否被限幅
END_VAR
VAR
    rTarget       : REAL;   // 无功目标
    rStep         : REAL;   // 本周期爬坡量
    rPrevQ        : REAL;   // 上周期指令
    bInit         : BOOL;   // 首次扫描
END_VAR
    IF NOT bInit THEN
        rPrevQ := 0.0;
        bInit := TRUE;
    END_IF;
    rVoltErr := rVoltSet - rVoltMeas;
    bLimited := FALSE;
    IF bEnable THEN
        // 电压闭环模式：按下垂特性由电压偏差算无功目标
        IF bVoltMode THEN
            rTarget := rDroop * rVoltErr;
        ELSE
            rTarget := rQset;
        END_IF;
        // 目标限幅
        IF rTarget > rQmax THEN
            rTarget := rQmax;
            bLimited := TRUE;
        END_IF;
        IF rTarget < rQmin THEN
            rTarget := rQmin;
            bLimited := TRUE;
        END_IF;
        // 爬坡逼近
        rStep := rRampQ * rDt;
        IF rTarget - rPrevQ > rStep THEN
            rQcmd := rPrevQ + rStep;
        ELSIF rPrevQ - rTarget > rStep THEN
            rQcmd := rPrevQ - rStep;
        ELSE
            rQcmd := rTarget;
        END_IF;
        rPrevQ := rQcmd;
    ELSE
        rQcmd := rPrevQ;
    END_IF;
END_FUNCTION_BLOCK
