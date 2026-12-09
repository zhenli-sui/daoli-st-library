(*==============================================================================
 * 组件名称 (Component)  : FB_DL_EmptyBagDetect
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（防空包）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_EmptyBagDetect
VAR_INPUT
    rFillWeight   : REAL;   // 充填称重值 g
    rMinWeight    : REAL;   // 最小合格重量 g
    rMaxWeight    : REAL;   // 最大合格重量 g
    rTolPct       : REAL;   // 复秤容差 %
    bRecheck      : BOOL;   // 触发复秤
    rDt           : REAL;   // 采样周期 s
    rRecheckTime  : REAL;   // 复秤稳定时间 s
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    bEmptyBag     : BOOL;   // 空包（低于最小重量）
    bOverweight   : BOOL;   // 超重
    bAccept       : BOOL;   // 合格
    bRecheckDone  : BOOL;   // 复秤是否完成
    rFinalWeight  : REAL;   // 复秤后最终重量 g
    rDevPct       : REAL;   // 复秤偏差 %
END_VAR
VAR
    rT            : REAL;   // 复秤计时
    rFirst        : REAL;   // 首次称重值
    bRechecking   : BOOL;   // 复秤中
END_VAR
    bEmptyBag := FALSE;
    bOverweight := FALSE;
    bAccept := FALSE;
    rDevPct := 0.0;
    IF bEnable THEN
        // 首次称重
        IF (NOT bRechecking) AND (NOT bRecheckDone) THEN
            rFirst := rFillWeight;
        END_IF;
        // 触发复秤
        IF bRecheck AND (NOT bRechecking) AND (NOT bRecheckDone) THEN
            bRechecking := TRUE;
            rT := 0.0;
        END_IF;
        // 复秤稳定计时
        IF bRechecking THEN
            rT := rT + rDt;
            IF rT >= rRecheckTime THEN
                bRechecking := FALSE;
                bRecheckDone := TRUE;
                rFinalWeight := rFillWeight;
                // 复秤偏差
                IF rFirst > 0.0001 THEN
                    rDevPct := (rFinalWeight - rFirst) / rFirst * 100.0;
                END_IF;
            END_IF;
        END_IF;
        // 未复秤时最终重量取当前值
        IF NOT bRecheckDone THEN
            rFinalWeight := rFillWeight;
        END_IF;
        // 判定
        IF rFinalWeight < rMinWeight THEN
            bEmptyBag := TRUE;
        ELSIF rFinalWeight > rMaxWeight THEN
            bOverweight := TRUE;
        ELSE
            bAccept := TRUE;
        END_IF;
    ELSE
        rFinalWeight := rFillWeight;
    END_IF;
END_FUNCTION_BLOCK
