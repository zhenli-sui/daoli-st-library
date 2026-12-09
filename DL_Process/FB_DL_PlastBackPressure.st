(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PlastBackPressure
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（塑化背压）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；注塑/挤出；单位由调用方统一（速度 mm/s、压力 bar、位置 mm、时间 s、温度 degC）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_PlastBackPressure
VAR_INPUT
    rBackPressSet : REAL;   // 背压设定 bar
    rPressFb      : REAL;   // 压力实测 bar
    rScrewRpm     : REAL;   // 螺杆转速 rpm
    rKp           : REAL;   // 比例增益
    rMaxRpm       : REAL;   // 转速上限 rpm
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rRpmCmd       : REAL;   // 螺杆转速指令 rpm
    bPressHigh    : BOOL;   // 背压是否超限（需降速）
    rErr          : REAL;   // 背压误差 bar
END_VAR
VAR
    rTrim         : REAL;   // 转速修正量
END_VAR
    rRpmCmd := 0.0;
    bPressHigh := FALSE;
    rErr := 0.0;
    IF bEnable THEN
        rErr := rBackPressSet - rPressFb;
        // 背压不足则提速塑化，过高则降速防过载
        rTrim := rKp * rErr;
        rRpmCmd := rScrewRpm + rTrim;
        // 转速上限保护
        IF rRpmCmd > rMaxRpm THEN
            rRpmCmd := rMaxRpm;
        END_IF;
        IF rRpmCmd < 0.0 THEN
            rRpmCmd := 0.0;
        END_IF;
        // 背压超设定 10% 判为超限
        IF rPressFb > rBackPressSet * 1.10 THEN
            bPressHigh := TRUE;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
