(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DeltaForwardKin
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（Delta 正解）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；Delta 并联机器人（Clavel 构型，平行四边形从动臂）；长度 mm、角度 deg
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_DeltaForwardKin
VAR_INPUT
    rA1Deg        : REAL;   // 主动臂 1 角度 deg（方位 90 度）
    rA2Deg        : REAL;   // 主动臂 2 角度 deg（方位 210 度）
    rA3Deg        : REAL;   // 主动臂 3 角度 deg（方位 330 度）
    rArmLen       : REAL;   // 主动臂长 mm
    rForearmLen   : REAL;   // 从动臂长 mm
    rBaseRadius   : REAL;   // 静平台半径 mm
    rPlatRadius   : REAL;   // 动平台半径 mm
    rGuessX       : REAL;   // 迭代初值 X mm
    rGuessY       : REAL;   // 迭代初值 Y mm
    rGuessZ       : REAL;   // 迭代初值 Z mm
    iMaxIter      : DINT;   // 最大迭代次数（建议 20~40）
    rTol          : REAL;   // 收敛阈值 mm（建议 0.001）
END_VAR
VAR_OUTPUT
    rX            : REAL;   // 动平台中心 X mm
    rY            : REAL;   // 动平台中心 Y mm
    rZ            : REAL;   // 动平台中心 Z mm
    bConverged    : BOOL;   // 是否收敛
    iIterUsed     : DINT;   // 实际迭代次数
    rResidual     : REAL;   // 收敛时的最大残差 mm
END_VAR
VAR
    rEx           : REAL;   // 当前肘点 X
    rEy           : REAL;   // 当前肘点 Y
    rEz           : REAL;   // 当前肘点 Z
    rDx           : REAL;   // 铰点差 X
    rDy           : REAL;   // 铰点差 Y
    rDz           : REAL;   // 铰点差 Z
    rF1           : REAL;   // 支链 1 残差
    rF2           : REAL;   // 支链 2 残差
    rF3           : REAL;   // 支链 3 残差
    rJ11          : REAL;   // 雅可比元素
    rJ12          : REAL;
    rJ13          : REAL;
    rJ21          : REAL;
    rJ22          : REAL;
    rJ23          : REAL;
    rJ31          : REAL;
    rJ32          : REAL;
    rJ33          : REAL;
    rDet          : REAL;   // 雅可比行列式
    rMx           : REAL;   // 克拉默替换矩阵元素
    rDxStep       : REAL;   // X 步长
    rDyStep       : REAL;   // Y 步长
    rDzStep       : REAL;   // Z 步长
    rStepSum      : REAL;   // 步长绝对值和
    rA            : REAL;   // 当前支链角度 rad
    rR            : REAL;   // 肘点径向半径
    iIter         : DINT;   // 迭代计数
END_VAR
    rX := rGuessX;
    rY := rGuessY;
    rZ := rGuessZ;
    bConverged := FALSE;
    iIterUsed := 0;
    rResidual := 0.0;
    IF rArmLen > 0.0 AND rForearmLen > 0.0 AND iMaxIter > 0 THEN
        FOR iIter := 1 TO iMaxIter DO
            iIterUsed := iIter;

            // ---- 支链 1：方位 90 度，径向 (0,1)
            rA := rA1Deg * 0.017453293;
            rR := rBaseRadius + rArmLen * COS(rA);
            rEx := 0.0;
            rEy := rR * 1.0;
            rEz := -rArmLen * SIN(rA);
            rDx := (rX + rPlatRadius * 0.0) - rEx;
            rDy := (rY + rPlatRadius * 1.0) - rEy;
            rDz := rZ - rEz;
            rF1 := rDx * rDx + rDy * rDy + rDz * rDz - rForearmLen * rForearmLen;
            rJ11 := 2.0 * rDx;
            rJ12 := 2.0 * rDy;
            rJ13 := 2.0 * rDz;

            // ---- 支链 2：方位 210 度，径向 (-0.866,-0.5)
            rA := rA2Deg * 0.017453293;
            rR := rBaseRadius + rArmLen * COS(rA);
            rEx := rR * -0.8660254;
            rEy := rR * -0.5;
            rEz := -rArmLen * SIN(rA);
            rDx := (rX + rPlatRadius * -0.8660254) - rEx;
            rDy := (rY + rPlatRadius * -0.5) - rEy;
            rDz := rZ - rEz;
            rF2 := rDx * rDx + rDy * rDy + rDz * rDz - rForearmLen * rForearmLen;
            rJ21 := 2.0 * rDx;
            rJ22 := 2.0 * rDy;
            rJ23 := 2.0 * rDz;

            // ---- 支链 3：方位 330 度，径向 (0.866,-0.5)
            rA := rA3Deg * 0.017453293;
            rR := rBaseRadius + rArmLen * COS(rA);
            rEx := rR * 0.8660254;
            rEy := rR * -0.5;
            rEz := -rArmLen * SIN(rA);
            rDx := (rX + rPlatRadius * 0.8660254) - rEx;
            rDy := (rY + rPlatRadius * -0.5) - rEy;
            rDz := rZ - rEz;
            rF3 := rDx * rDx + rDy * rDy + rDz * rDz - rForearmLen * rForearmLen;
            rJ31 := 2.0 * rDx;
            rJ32 := 2.0 * rDy;
            rJ33 := 2.0 * rDz;

            // ---- 雅可比行列式
            rDet := rJ11 * (rJ22 * rJ33 - rJ23 * rJ32)
                    - rJ12 * (rJ21 * rJ33 - rJ23 * rJ31)
                    + rJ13 * (rJ21 * rJ32 - rJ22 * rJ31);
            // 奇异则退出，不返回假解
            IF rDet > -0.000000001 AND rDet < 0.000000001 THEN
                EXIT;
            END_IF;

            // ---- 克拉默法则解 J*d = -F
            rMx := (-rF1) * (rJ22 * rJ33 - rJ23 * rJ32)
                   - rJ12 * ((-rF2) * rJ33 - rJ23 * (-rF3))
                   + rJ13 * ((-rF2) * rJ32 - rJ22 * (-rF3));
            rDxStep := rMx / rDet;
            rMx := rJ11 * ((-rF2) * rJ33 - rJ23 * (-rF3))
                   - (-rF1) * (rJ21 * rJ33 - rJ23 * rJ31)
                   + rJ13 * (rJ21 * (-rF3) - (-rF2) * rJ31);
            rDyStep := rMx / rDet;
            rMx := rJ11 * (rJ22 * (-rF3) - (-rF2) * rJ32)
                   - rJ12 * (rJ21 * (-rF3) - (-rF2) * rJ31)
                   + (-rF1) * (rJ21 * rJ32 - rJ22 * rJ31);
            rDzStep := rMx / rDet;

            rX := rX + rDxStep;
            rY := rY + rDyStep;
            rZ := rZ + rDzStep;

            // 步长绝对值和（ST 无 ABS 通用依赖，用分支）
            rStepSum := 0.0;
            IF rDxStep >= 0.0 THEN
                rStepSum := rStepSum + rDxStep;
            ELSE
                rStepSum := rStepSum - rDxStep;
            END_IF;
            IF rDyStep >= 0.0 THEN
                rStepSum := rStepSum + rDyStep;
            ELSE
                rStepSum := rStepSum - rDyStep;
            END_IF;
            IF rDzStep >= 0.0 THEN
                rStepSum := rStepSum + rDzStep;
            ELSE
                rStepSum := rStepSum - rDzStep;
            END_IF;

            // 收敛判据
            IF rStepSum < rTol THEN
                bConverged := TRUE;
                rResidual := rStepSum;
                EXIT;
            END_IF;
        END_FOR;
        // 未收敛则结果不可信，标记并保留末次迭代值供诊断
        IF NOT bConverged THEN
            rResidual := rStepSum;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
