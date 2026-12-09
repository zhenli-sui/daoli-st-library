(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClampForceProfile
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 道莅自研 clean-room（锁模力曲线）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；注塑/挤出；单位由调用方统一（速度 mm/s、压力 bar、位置 mm、时间 s、温度 degC）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION FC_DL_ClampForceProfile : REAL
VAR_INPUT
    rPos         : REAL;   // 动模板位置 mm
    rPosClose    : REAL;   // 合模起始位置 mm
    rPosLock     : REAL;   // 锁模到位位置 mm
    rForceLow    : REAL;   // 低压锁模力 kN（保护模具）
    rForceHigh   : REAL;   // 高压锁模力 kN
END_VAR
VAR_OUTPUT
    rForceSet    : REAL;   // 当前锁模力设定 kN
    iStage       : DINT;   // 阶段（0=未合模，1=低压，2=高压）
END_VAR
VAR
    rSpan        : REAL;   // 位置区间
    rRatio       : REAL;   // 归一化位置
END_VAR
    rForceSet := 0.0;
    iStage := 0;
    rSpan := rPosClose - rPosLock;
    // 区间退化时按位置直接判阶段
    IF rSpan <= 0.0001 THEN
        IF rPos >= rPosLock THEN
            iStage := 2;
            rForceSet := rForceHigh;
        END_IF;
    ELSE
        rRatio := (rPosClose - rPos) / rSpan;
        // 未开始合模
        IF rPos > rPosClose THEN
            iStage := 0;
            rForceSet := 0.0;
        ELSIF rRatio < 0.85 THEN
            // 低压段：慢速合模，保护模具
            iStage := 1;
            rForceSet := rForceLow;
        ELSE
            // 高压段：建压锁模
            iStage := 2;
            rForceSet := rForceLow + (rForceHigh - rForceLow) * (rRatio - 0.85) / 0.15;
            // 不超过高压设定
            IF rForceSet > rForceHigh THEN
                rForceSet := rForceHigh;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION
