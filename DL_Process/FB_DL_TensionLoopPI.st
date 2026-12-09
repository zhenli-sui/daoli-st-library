(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TensionLoopPI
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（张力闭环）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_TensionLoopPI
VAR_INPUT
    rSet         : REAL;   // 张力设定 N
    rFb          : REAL;   // 张力实测 N
    rKp          : REAL;   // 比例增益
    rKi          : REAL;   // 积分增益 1/s
    rOutMax      : REAL;   // 输出上限
    rOutMin      : REAL;   // 输出下限
    rDt          : REAL;   // 控制周期 s
    bEnable      : BOOL;   // 使能
    bReset       : BOOL;   // 复位积分
END_VAR
VAR_OUTPUT
    rOut         : REAL;   // 控制输出
    rIntegral    : REAL;   // 积分项当前值
    bSat         : BOOL;   // 输出是否饱和
END_VAR
VAR
    rErr         : REAL;   // 误差
    rInteg       : REAL;   // 积分累加器
    rRaw         : REAL;   // 未限幅输出
    rLo          : REAL;   // 有效下限
END_VAR
    rOut := 0.0;
    bSat := FALSE;
    // 上限小于下限时按安全侧处理：下限取 0
    rLo := rOutMin;
    IF rOutMax <= rOutMin THEN
        rLo := 0.0;
    END_IF;
    IF bReset THEN
        rInteg := 0.0;
    END_IF;
    IF bEnable THEN
        rErr := rSet - rFb;
        // 先算未限幅输出，判断是否饱和
        rRaw := rKp * rErr + rInteg;
        // 抗积分饱和：已饱和且误差同向时不积分
        IF NOT ((rRaw > rOutMax AND rErr > 0.0) OR (rRaw < rLo AND rErr < 0.0)) THEN
            rInteg := rInteg + rKi * rErr * rDt;
        END_IF;
        // 积分项限幅到输出区间
        IF rInteg > rOutMax THEN
            rInteg := rOutMax;
        END_IF;
        IF rInteg < rLo THEN
            rInteg := rLo;
        END_IF;
        rRaw := rKp * rErr + rInteg;
        // 输出限幅
        IF rRaw > rOutMax THEN
            rRaw := rOutMax;
            bSat := TRUE;
        END_IF;
        IF rRaw < rLo THEN
            rRaw := rLo;
            bSat := TRUE;
        END_IF;
        rOut := rRaw;
    END_IF;
    rIntegral := rInteg;
END_FUNCTION_BLOCK
