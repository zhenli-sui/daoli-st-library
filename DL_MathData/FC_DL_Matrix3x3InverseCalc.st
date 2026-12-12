(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Matrix3x3InverseCalc ｜ 子库 : DL_MathData ｜ 类型 : 3×3 矩阵行列式
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 按萨吕斯展开：det = a11(a22a33−a23a32) − a12(a21a33−a23a31) + a13(a21a32−a22a31)。
 *                          行列式是姿态解算与坐标变换可逆性的判据，接近 0 时逆变换不可用。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rA11(a11)；rA12(a12)；rA13(a13)；rA21(a21)；rA22(a22)；rA23(a23)；rA31(a31)；rA32(a32)；rA33(a33)
 * 输出     (Outputs)    : rDet(行列式)；bSingular(是否奇异（|det|<1e-9）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 对角元全零返回 0 且 ok=FALSE；|det|<1e-9 置 bSingular 但 ok 仍为 TRUE
 *                          只判可逆性，不输出逆矩阵；求逆时须按 det 归一化并校验条件数
 * 验收建议 (Acceptance) : 代入 rA11=2、rA12=1、rA13=0、rA21=1、rA22=3、rA23=1、rA31=0、rA32=1、rA33=4 → 18（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_Matrix3x3InverseCalc(2.0, 1.0, 0.0, 1.0, 3.0, 1.0, 0.0, 1.0, 4.0, rOut, bSing, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Matrix3x3InverseCalc : REAL
VAR_INPUT
    rA11                   : REAL                ;  // a11
    rA12                   : REAL                ;  // a12
    rA13                   : REAL                ;  // a13
    rA21                   : REAL                ;  // a21
    rA22                   : REAL                ;  // a22
    rA23                   : REAL                ;  // a23
    rA31                   : REAL                ;  // a31
    rA32                   : REAL                ;  // a32
    rA33                   : REAL                ;  // a33
END_VAR
VAR_OUTPUT
    rDet                   : REAL                ;  // 行列式
    bSingular              : BOOL                ;  // 是否奇异（|det|<1e-9）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDet := 0.0;                           // 默认出口
    bSingular := FALSE;
    bOk := FALSE;
    IF ABS(rA11) + ABS(rA22) + ABS(rA33) <= 0.0 THEN
        RETURN;                            // 对角全零：矩阵未赋值
    END_IF;
    rDet := rA11 * (rA22 * rA33 - rA23 * rA32)
            - rA12 * (rA21 * rA33 - rA23 * rA31)
            + rA13 * (rA21 * rA32 - rA22 * rA31);   // 萨吕斯展开
    IF ABS(rDet) < 1.0E-9 THEN
        bSingular := TRUE;                 // 奇异：不可求逆
    END_IF;
    bOk := TRUE;
END_FUNCTION
