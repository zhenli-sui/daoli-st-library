(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ScaraForwardKin
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（Scara 正解）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；起重与机器人；单位由调用方统一（长度 m 或 mm、角度 deg、角速度 rad/s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_ScaraForwardKin
VAR_INPUT
    rJ1Deg        : REAL;   // 大臂关节角 deg
    rJ2Deg        : REAL;   // 小臂关节角 deg
    rZ            : REAL;   // Z 轴位置 mm
    rL1           : REAL;   // 大臂长 mm
    rL2           : REAL;   // 小臂长 mm
END_VAR
VAR_OUTPUT
    rX            : REAL;   // 末端 X mm
    rY            : REAL;   // 末端 Y mm
    rZout         : REAL;   // 末端 Z mm
    rReach        : REAL;   // 末端到基座距离 mm
    bValid        : BOOL;   // 参数是否有效
END_VAR
VAR
    rA1           : REAL;   // 大臂弧度
    rA12          : REAL;   // 大臂+小臂弧度
END_VAR
    rX := 0.0;
    rY := 0.0;
    rZout := rZ;
    rReach := 0.0;
    bValid := (rL1 > 0.0) AND (rL2 > 0.0);
    IF bValid THEN
        rA1 := rJ1Deg * 0.017453293;
        rA12 := (rJ1Deg + rJ2Deg) * 0.017453293;
        // 平面二连杆正解
        rX := rL1 * COS(rA1) + rL2 * COS(rA12);
        rY := rL1 * SIN(rA1) + rL2 * SIN(rA12);
        // 末端到基座距离
        rReach := rX * rX + rY * rY;
        IF rReach > 0.0 THEN
            rReach := rReach;
            rReach := (rReach + (rX * rX + rY * rY) / rReach) / 2.0;
            rReach := (rReach + (rX * rX + rY * rY) / rReach) / 2.0;
            rReach := (rReach + (rX * rX + rY * rY) / rReach) / 2.0;
            rReach := (rReach + (rX * rX + rY * rY) / rReach) / 2.0;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
