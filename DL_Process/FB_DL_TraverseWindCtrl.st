(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TraverseWindCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（横移排线）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；卷绕/张力控制；单位由调用方统一（线速 m/min、角速度 rpm、张力 N、卷径 m）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_TraverseWindCtrl
VAR_INPUT
    rPosFb       : REAL;   // 横移当前位置 mm
    rStroke      : REAL;   // 排线行程 mm
    rPitchMm     : REAL;   // 每圈排线节距 mm
    rLineSpeed   : REAL;   // 线速度 m/min
    rDiameter    : REAL;   // 当前卷径 m
    rDt          : REAL;   // 控制周期 s
    bEnable      : BOOL;   // 使能
    bReverse     : BOOL;   // 外部强制换向
END_VAR
VAR_OUTPUT
    rPosCmd      : REAL;   // 横移位置指令 mm
    bDirFwd      : BOOL;   // 当前方向（TRUE=正向）
    rRpmTurns    : REAL;   // 折算卷辊转速 rpm（供节距核算）
END_VAR
VAR
    rTravel      : REAL;   // 本周期横移量 mm
    rSpeedMmS    : REAL;   // 横移线速度 mm/s
END_VAR
    rPosCmd := rPosFb;
    rRpmTurns := 0.0;
    IF bEnable THEN
        // 由线速度与卷径算卷辊转速
        IF rDiameter > 0.0001 THEN
            rRpmTurns := rLineSpeed / (3.14159265 * rDiameter) * 1000.0;
        END_IF;
        // 横移速度 = 转速 * 节距（每转走一个节距）
        rSpeedMmS := rRpmTurns * rPitchMm / 60.0;
        rTravel := rSpeedMmS * rDt;
        IF bReverse THEN
            bDirFwd := NOT bDirFwd;
        END_IF;
        // 正向走
        IF bDirFwd THEN
            rPosCmd := rPosFb + rTravel;
            // 到达上换向点则反向
            IF rPosCmd >= rStroke THEN
                rPosCmd := rStroke;
                bDirFwd := FALSE;
            END_IF;
        ELSE
            // 反向走
            rPosCmd := rPosFb - rTravel;
            // 到达下换向点则正向
            IF rPosCmd <= 0.0 THEN
                rPosCmd := 0.0;
                bDirFwd := TRUE;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
