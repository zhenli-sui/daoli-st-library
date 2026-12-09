(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MultiZoneSyncRamp
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 道莅自研 clean-room（多温区同步）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；注塑/挤出；单位由调用方统一（速度 mm/s、压力 bar、位置 mm、时间 s、温度 degC）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION FC_DL_MultiZoneSyncRamp : REAL
VAR_INPUT
    rSetFinal    : REAL;   // 最终设定温度 degC
    rSetStart    : REAL;   // 起始设定温度 degC
    rRampRate    : REAL;   // 升温速率 degC/s
    rElapsed     : REAL;   // 已用时间 s
    rZoneLag     : REAL;   // 本温区滞后补偿 s（各区错开，避免局部过热）
END_VAR
VAR_OUTPUT
    rSetNow      : REAL;   // 当前设定温度 degC
    bRampDone    : BOOL;   // 升温是否完成
END_VAR
VAR
    rNeed        : REAL;   // 需要的总时间 s
    rEff         : REAL;   // 扣除滞后后的有效时间 s
END_VAR
    rSetNow := rSetStart;
    bRampDone := FALSE;
    rNeed := 0.0;
    rEff := rElapsed - rZoneLag;
    // 滞后未走完时保持起始温度
    IF rEff < 0.0 THEN
        rEff := 0.0;
    END_IF;
    // 温升为正时才需要斜坡；降温直接到位
    IF rSetFinal > rSetStart AND rRampRate > 0.0001 THEN
        rNeed := (rSetFinal - rSetStart) / rRampRate;
        IF rEff >= rNeed THEN
            rSetNow := rSetFinal;
            bRampDone := TRUE;
        ELSE
            rSetNow := rSetStart + rRampRate * rEff;
        END_IF;
    ELSE
        rSetNow := rSetFinal;
        bRampDone := TRUE;
    END_IF;
END_FUNCTION
