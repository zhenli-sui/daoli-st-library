(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ScaraInverseKin
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（Scara 逆解）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；起重与机器人；单位由调用方统一（长度 m 或 mm、角度 deg、角速度 rad/s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_ScaraInverseKin
VAR_INPUT
    rX            : REAL;   // 目标 X mm
    rY            : REAL;   // 目标 Y mm
    rL1           : REAL;   // 大臂长 mm
    rL2           : REAL;   // 小臂长 mm
    bElbowLeft    : BOOL;   // TRUE=左手系解；FALSE=右手系解
END_VAR
VAR_OUTPUT
    rJ1Deg        : REAL;   // 大臂关节角 deg
    rJ2Deg        : REAL;   // 小臂关节角 deg
    bReachable    : BOOL;   // 目标是否可达
    rDist         : REAL;   // 目标到基座距离 mm
END_VAR
VAR
    rD2           : REAL;   // 距离平方
    rCosJ2        : REAL;   // 小臂角余弦
    rCosJ1        : REAL;   // 大臂角余弦
    rSinJ1        : REAL;   // 大臂角正弦
    rBeta         : REAL;   // 目标方位角 rad
    rPhi          : REAL;   // 大臂偏置角 rad
END_VAR
    rJ1Deg := 0.0;
    rJ2Deg := 0.0;
    bReachable := FALSE;
    rDist := 0.0;
    IF rL1 > 0.0 AND rL2 > 0.0 THEN
        rD2 := rX * rX + rY * rY;
        // 牛顿迭代开方（避免依赖 SQRT）
        IF rD2 > 0.0 THEN
            rDist := rD2;
            rDist := (rDist + rD2 / rDist) / 2.0;
            rDist := (rDist + rD2 / rDist) / 2.0;
            rDist := (rDist + rD2 / rDist) / 2.0;
            rDist := (rDist + rD2 / rDist) / 2.0;
        END_IF;
        // 余弦定理求小臂角
        rCosJ2 := (rD2 - rL1 * rL1 - rL2 * rL2) / (2.0 * rL1 * rL2);
        // 可达性判定：余弦值必须在 [-1,1]
        IF rCosJ2 >= -1.0 AND rCosJ2 <= 1.0 THEN
            bReachable := TRUE;
            // 用 ACOS 求小臂角（平台已验证可用）
            rJ2Deg := ACOS(rCosJ2) * 57.29578;
            IF NOT bElbowLeft THEN
                rJ2Deg := -rJ2Deg;
            END_IF;
            // 大臂角 = 目标方位角 - 偏置角
            rBeta := ATAN2(rY, rX);
            rCosJ1 := (rL1 + rL2 * COS(rJ2Deg * 0.017453293)) / rDist;
            rSinJ1 := (rL2 * SIN(rJ2Deg * 0.017453293)) / rDist;
            rPhi := ATAN2(rSinJ1, rCosJ1);
            rJ1Deg := (rBeta - rPhi) * 57.29578;
            // 角度归一化到 -180..180
            IF rJ1Deg > 180.0 THEN
                rJ1Deg := rJ1Deg - 360.0;
            END_IF;
            IF rJ1Deg < -180.0 THEN
                rJ1Deg := rJ1Deg + 360.0;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
