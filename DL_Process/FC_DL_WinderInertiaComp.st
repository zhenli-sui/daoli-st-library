(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WinderInertiaComp
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 道莅自研 clean-room（惯量补偿）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION FC_DL_WinderInertiaComp : REAL
VAR_INPUT
    rDensity     : REAL;   // 卷材密度 kg/m3
    rWidth       : REAL;   // 卷材宽幅 m
    rDiameter    : REAL;   // 当前卷径 m
    rAccelRpmS   : REAL;   // 角加速度 rpm/s
END_VAR
VAR_OUTPUT
    rInertia     : REAL;   // 转动惯量 kg·m2
    rTorqueFf    : REAL;   // 惯量补偿转矩 N·m
END_VAR
VAR
    rD2          : REAL;   // 卷径平方
    rD4          : REAL;   // 卷径四次方
    rAlpha       : REAL;   // 角加速度 rad/s2
END_VAR
    rInertia := 0.0;
    rTorqueFf := 0.0;
    rD2 := rDiameter * rDiameter;
    rD4 := rD2 * rD2;
    // 实心圆柱绕轴惯量 J = rho * pi * w * d^4 / 32
    rInertia := rDensity * 3.14159265 * rWidth * rD4 / 32.0;
    // rpm/s -> rad/s2
    rAlpha := rAccelRpmS * 0.104719755;
    // 惯量补偿转矩 T = J * alpha
    rTorqueFf := rInertia * rAlpha;
END_FUNCTION
