(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TaperTensionCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 道莅自研 clean-room（张力闭环）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION FC_DL_TaperTensionCalc : REAL
VAR_INPUT
    rBaseTension : REAL;   // 基础张力（空卷时）N
    rDiameter    : REAL;   // 当前卷径 m
    rMinDiam     : REAL;   // 最小卷径 m
    rMaxDiam     : REAL;   // 最大卷径 m
    rTaperPct    : REAL;   // 锥度百分比（0=恒张力，100=满卷时降到 0）
END_VAR
VAR_OUTPUT
    rTension     : REAL;   // 目标张力 N
    rRatio       : REAL;   // 卷径比（0..1）
END_VAR
VAR
    rSpan        : REAL;   // 卷径区间跨度
END_VAR
    rTension := rBaseTension;
    rRatio := 0.0;
    rSpan := rMaxDiam - rMinDiam;
    // 卷径区间退化时按基础张力输出，避免除零
    IF rSpan > 0.0001 THEN
        rRatio := (rDiameter - rMinDiam) / rSpan;
        // 卷径比限幅到 0..1
        IF rRatio < 0.0 THEN
            rRatio := 0.0;
        END_IF;
        IF rRatio > 1.0 THEN
            rRatio := 1.0;
        END_IF;
        // 锥度张力：随卷径增大线性降张力，抵消外层易皱
        rTension := rBaseTension * (1.0 - rTaperPct / 100.0 * rRatio);
        // 张力不得为负
        IF rTension < 0.0 THEN
            rTension := 0.0;
        END_IF;
    END_IF;
END_FUNCTION
