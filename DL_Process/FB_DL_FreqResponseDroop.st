(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FreqResponseDroop
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（频率响应）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_FreqResponseDroop
VAR_INPUT
    rFreqMeas     : REAL;   // 电网频率实测 Hz
    rFreqNom      : REAL;   // 额定频率 Hz（50 或 60）
    rDeadbandHz   : REAL;   // 调频死区 Hz
    rDroopPct     : REAL;   // 下垂率 %（如 5 表示 5%）
    rPnom         : REAL;   // 额定有功 kW
    rPmax         : REAL;   // 最大有功 kW
    rDt           : REAL;   // 控制周期 s
    rRampKwS      : REAL;   // 响应爬坡 kW/s
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rDeltaKw      : REAL;   // 频率响应有功增量 kW
    rCmdKw        : REAL;   // 叠加后的有功指令 kW
    bInDeadband   : BOOL;   // 是否在死区内
END_VAR
VAR
    rFreqErr      : REAL;   // 频率偏差 Hz
    rTarget       : REAL;   // 目标增量 kW
    rStep         : REAL;   // 本周期爬坡量
    rPrevDelta    : REAL;   // 上周期增量
    bInit         : BOOL;   // 首次扫描
END_VAR
    IF NOT bInit THEN
        rPrevDelta := 0.0;
        bInit := TRUE;
    END_IF;
    bInDeadband := FALSE;
    rFreqErr := rFreqNom - rFreqMeas;
    IF bEnable THEN
        // 死区判定
        IF rFreqErr < 0.0 THEN
            IF -rFreqErr <= rDeadbandHz THEN
                bInDeadband := TRUE;
            END_IF;
        ELSE
            IF rFreqErr <= rDeadbandHz THEN
                bInDeadband := TRUE;
            END_IF;
        END_IF;
        // 死区内目标增量为 0
        IF bInDeadband THEN
            rTarget := 0.0;
        ELSE
            // 下垂：dP = -Pnom * (dF/Fnom) / (droop/100)
            rTarget := rPnom * (rFreqErr / rFreqNom) / (rDroopPct / 100.0);
        END_IF;
        // 增量限幅到 [-Pnom, Pmax-Pnom]
        IF rTarget > rPmax - rPnom THEN
            rTarget := rPmax - rPnom;
        END_IF;
        IF rTarget < -rPnom THEN
            rTarget := -rPnom;
        END_IF;
        // 爬坡
        rStep := rRampKwS * rDt;
        IF rTarget - rPrevDelta > rStep THEN
            rDeltaKw := rPrevDelta + rStep;
        ELSIF rPrevDelta - rTarget > rStep THEN
            rDeltaKw := rPrevDelta - rStep;
        ELSE
            rDeltaKw := rTarget;
        END_IF;
        rPrevDelta := rDeltaKw;
        rCmdKw := rPnom + rDeltaKw;
        // 最终指令不超上限
        IF rCmdKw > rPmax THEN
            rCmdKw := rPmax;
        END_IF;
        IF rCmdKw < 0.0 THEN
            rCmdKw := 0.0;
        END_IF;
    ELSE
        rDeltaKw := rPrevDelta;
        rCmdKw := rPnom;
    END_IF;
END_FUNCTION_BLOCK
