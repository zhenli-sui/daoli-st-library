(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SurfaceWinderCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（表面卷绕）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_SurfaceWinderCtrl
VAR_INPUT
    rLineSpeedSet : REAL;   // 设定线速度 m/min
    rTensionSet   : REAL;   // 设定张力 N
    rDiameter     : REAL;   // 当前卷径 m
    rDriveRpm     : REAL;   // 驱动辊当前转速 rpm
    rTensionFb    : REAL;   // 张力实测 N
    rKp           : REAL;   // 张力环比例增益
    rDt           : REAL;   // 控制周期 s
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rDriveRpmCmd  : REAL;   // 驱动辊转速指令 rpm
    rSpeedTrim    : REAL;   // 线速度修正量 m/min（正=加速收卷）
    bSat          : BOOL;   // 指令是否饱和
END_VAR
VAR
    rErr          : REAL;   // 张力误差 N
    rTrim         : REAL;   // 未限幅的修正量
    rMaxTrim      : REAL;   // 修正量上限 m/min
END_VAR
    rDriveRpmCmd := rDriveRpm;
    rSpeedTrim := 0.0;
    bSat := FALSE;
    rMaxTrim := rLineSpeedSet * 0.10;
    IF bEnable THEN
        // 表面卷绕：驱动辊线速必须略高于卷材线速，靠速差建立张力
        rErr := rTensionSet - rTensionFb;
        // 张力不足则加速驱动辊，过紧则减速
        rTrim := rKp * rErr * rDt;
        // 修正量限幅，防止速差过大打滑
        IF rTrim > rMaxTrim THEN
            rTrim := rMaxTrim;
            bSat := TRUE;
        END_IF;
        IF rTrim < -rMaxTrim THEN
            rTrim := -rMaxTrim;
            bSat := TRUE;
        END_IF;
        rSpeedTrim := rTrim;
        // 由线速度与卷径反算驱动辊转速：n = v / (pi * d) * 1000
        IF rDiameter > 0.0001 THEN
            rDriveRpmCmd := (rLineSpeedSet + rTrim) / (3.14159265 * rDiameter) * 1000.0;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
