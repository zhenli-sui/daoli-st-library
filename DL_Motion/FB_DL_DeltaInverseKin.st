(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DeltaInverseKin
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（Delta 逆解）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；Delta 并联机器人（Clavel 构型，平行四边形从动臂）；长度 mm、角度 deg
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_DeltaInverseKin
VAR_INPUT
    rX            : REAL;   // 动平台中心目标 X mm
    rY            : REAL;   // 动平台中心目标 Y mm
    rZ            : REAL;   // 动平台中心目标 Z mm（向下为负）
    rArmLen       : REAL;   // 主动臂长 mm
    rForearmLen   : REAL;   // 从动臂长 mm
    rBaseRadius   : REAL;   // 静平台半径 mm
    rPlatRadius   : REAL;   // 动平台半径 mm
END_VAR
VAR_OUTPUT
    rA1Deg        : REAL;   // 主动臂 1 角度 deg（方位 90 度）
    rA2Deg        : REAL;   // 主动臂 2 角度 deg（方位 210 度）
    rA3Deg        : REAL;   // 主动臂 3 角度 deg（方位 330 度）
    bReachable    : BOOL;   // 三支链是否全部可达
END_VAR
VAR
    rUx           : REAL;   // 当前支链径向单位向量 X
    rUy           : REAL;   // 当前支链径向单位向量 Y
    rTx           : REAL;   // 当前支链切向单位向量 X
    rTy           : REAL;   // 当前支链切向单位向量 Y
    rRadial       : REAL;   // 径向差 mm
    rTangent      : REAL;   // 切向差 mm（平行四边形从动臂必须计入）
    rVert         : REAL;   // 竖直差 mm
    rK            : REAL;   // 余弦定理右端
    rRho          : REAL;   // 径向-竖直平面距离
    rArg          : REAL;   // acos 自变量
    rPsi          : REAL;   // 平面内方位角 rad
    rAng          : REAL;   // 本支链解得角度 deg
END_VAR
    rA1Deg := 0.0;
    rA2Deg := 0.0;
    rA3Deg := 0.0;
    bReachable := FALSE;
    IF rArmLen > 0.0 AND rForearmLen > 0.0 THEN
        bReachable := TRUE;

        // ---- 支链 1：方位 90 度，径向 (0,1)，切向 (-1,0)
        rUx := 0.0;
        rUy := 1.0;
        rTx := -1.0;
        rTy := 0.0;
        rRadial := (rX * rUx + rY * rUy) + rPlatRadius - rBaseRadius;
        rTangent := rX * rTx + rY * rTy;
        rVert := rZ;
        rK := (rArmLen * rArmLen + rRadial * rRadial + rTangent * rTangent
               + rVert * rVert - rForearmLen * rForearmLen) / (2.0 * rArmLen);
        rRho := SQRT(rRadial * rRadial + rVert * rVert);
        IF rRho > 0.0001 THEN
            rArg := rK / rRho;
            IF rArg >= -1.0 AND rArg <= 1.0 THEN
                rPsi := ATAN2(rVert, rRadial);
                rAng := (-rPsi - ACOS(rArg)) * 57.29578;
                rA1Deg := rAng;
            ELSE
                bReachable := FALSE;
            END_IF;
        ELSE
            bReachable := FALSE;
        END_IF;

        // ---- 支链 2：方位 210 度，径向 (-0.866,-0.5)，切向 (0.5,-0.866)
        IF bReachable THEN
            rUx := -0.8660254;
            rUy := -0.5;
            rTx := 0.5;
            rTy := -0.8660254;
            rRadial := (rX * rUx + rY * rUy) + rPlatRadius - rBaseRadius;
            rTangent := rX * rTx + rY * rTy;
            rVert := rZ;
            rK := (rArmLen * rArmLen + rRadial * rRadial + rTangent * rTangent
                   + rVert * rVert - rForearmLen * rForearmLen) / (2.0 * rArmLen);
            rRho := SQRT(rRadial * rRadial + rVert * rVert);
            IF rRho > 0.0001 THEN
                rArg := rK / rRho;
                IF rArg >= -1.0 AND rArg <= 1.0 THEN
                    rPsi := ATAN2(rVert, rRadial);
                    rAng := (-rPsi - ACOS(rArg)) * 57.29578;
                    rA2Deg := rAng;
                ELSE
                    bReachable := FALSE;
                END_IF;
            ELSE
                bReachable := FALSE;
            END_IF;
        END_IF;

        // ---- 支链 3：方位 330 度，径向 (0.866,-0.5)，切向 (-0.5,-0.866)
        IF bReachable THEN
            rUx := 0.8660254;
            rUy := -0.5;
            rTx := -0.5;
            rTy := -0.8660254;
            rRadial := (rX * rUx + rY * rUy) + rPlatRadius - rBaseRadius;
            rTangent := rX * rTx + rY * rTy;
            rVert := rZ;
            rK := (rArmLen * rArmLen + rRadial * rRadial + rTangent * rTangent
                   + rVert * rVert - rForearmLen * rForearmLen) / (2.0 * rArmLen);
            rRho := SQRT(rRadial * rRadial + rVert * rVert);
            IF rRho > 0.0001 THEN
                rArg := rK / rRho;
                IF rArg >= -1.0 AND rArg <= 1.0 THEN
                    rPsi := ATAN2(rVert, rRadial);
                    rAng := (-rPsi - ACOS(rArg)) * 57.29578;
                    rA3Deg := rAng;
                ELSE
                    bReachable := FALSE;
                END_IF;
            ELSE
                bReachable := FALSE;
            END_IF;
        END_IF;

        // 不可达时三臂角清零，不留半解
        IF NOT bReachable THEN
            rA1Deg := 0.0;
            rA2Deg := 0.0;
            rA3Deg := 0.0;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
