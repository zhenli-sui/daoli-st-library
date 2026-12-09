(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Pid2TempAntiOvershoot
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（2PID 抗超调）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；注塑/挤出；单位由调用方统一（速度 mm/s、压力 bar、位置 mm、时间 s、温度 degC）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_Pid2TempAntiOvershoot
VAR_INPUT
    rSet         : REAL;   // 温度设定 degC
    rPv          : REAL;   // 温度实测 degC
    rKp          : REAL;   // 比例增益
    rKi          : REAL;   // 积分增益 1/s
    rKd          : REAL;   // 微分增益 s
    rOutMax      : REAL;   // 输出上限 %
    rOutMin      : REAL;   // 输出下限 %
    rDt          : REAL;   // 控制周期 s
    bEnable      : BOOL;   // 使能
    bReset       : BOOL;   // 复位
END_VAR
VAR_OUTPUT
    rOutHeat     : REAL;   // 加热输出 %
    rOutCool     : REAL;   // 制冷输出 %（与加热互斥）
    bOvershoot   : BOOL;   // 是否已超调
    rIntegral    : REAL;   // 积分项当前值
END_VAR
VAR
    rErr         : REAL;   // 当前误差
    rPrevPv      : REAL;   // 上周期 PV（微分用）
    rInteg       : REAL;   // 积分累加器
    rDeriv       : REAL;   // 微分项
    rRaw         : REAL;   // 未限幅输出
    rPeak        : REAL;   // 本次升温过程 PV 峰值
    bInit        : BOOL;   // 首次扫描标志
END_VAR
    rOutHeat := 0.0;
    rOutCool := 0.0;
    IF bReset THEN
        rInteg := 0.0;
        bInit := FALSE;
        rPeak := 0.0;
    END_IF;
    IF NOT bInit THEN
        rPrevPv := rPv;
        rPeak := rPv;
        bInit := TRUE;
    END_IF;
    IF bEnable THEN
        rErr := rSet - rPv;
        // 记录峰值用于超调判定
        IF rPv > rPeak THEN
            rPeak := rPv;
        END_IF;
        bOvershoot := (rPeak > rSet + 0.5) AND (rPv < rPeak - 0.1);
        // 微分取 PV 的负向变化（对测量求导，避免设定值阶跃冲击）
        rDeriv := -rKd * (rPv - rPrevPv) / rDt;
        // 抗超调：PV 已超过设定时停止正向积分
        IF NOT (rErr < 0.0 AND rInteg > 0.0) THEN
            rInteg := rInteg + rKi * rErr * rDt;
        END_IF;
        // 积分限幅
        IF rInteg > rOutMax THEN
            rInteg := rOutMax;
        END_IF;
        IF rInteg < rOutMin THEN
            rInteg := rOutMin;
        END_IF;
        rRaw := rKp * rErr + rInteg + rDeriv;
        // 双输出：正侧加热，负侧制冷，互斥
        IF rRaw >= 0.0 THEN
            IF rRaw > rOutMax THEN
                rRaw := rOutMax;
            END_IF;
            rOutHeat := rRaw;
            rOutCool := 0.0;
        ELSE
            IF rRaw < rOutMin THEN
                rRaw := rOutMin;
            END_IF;
            rOutHeat := 0.0;
            rOutCool := -rRaw;
        END_IF;
        rPrevPv := rPv;
    END_IF;
    rIntegral := rInteg;
END_FUNCTION_BLOCK
