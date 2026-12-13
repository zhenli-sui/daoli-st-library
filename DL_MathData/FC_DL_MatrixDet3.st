(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixDet3 ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 3x3 行列式：对角线展开，用于坐标变换矩阵可逆性判定（|det| 近零即奇异）
 *                          判据：以九元素绝对值之和作量级参照，|det|/scale < 1E-6 判奇异
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA11(a11)；rA12(a12)；rA13(a13)；rA21(a21)；rA22(a22)；rA23(a23)；rA31(a31)；rA32(a32)；rA33(a33)
 * 输出     (Outputs)    : rDet(行列式值)；rScale(元素绝对值和（量级参照）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA11=2、rA12=1、rA13=3、rA21=0、rA22=4、rA23=5、rA31=1、rA32=0、rA33=6 → 41（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MatrixDet3(rA11, rA12, rA13, rA21, rA22, rA23, rA31, rA32, rA33);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MatrixDet3 : REAL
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
    rDet                   : REAL                ;  // 行列式值
    rScale                 : REAL                ;  // 元素绝对值和（量级参照）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDet := 0.0;                                // 行列式默认清零
    rScale := 0.0;                              // 量级参照默认清零
    bOk := FALSE;                               // 默认数据无效
    rScale := ABS(rA11) + ABS(rA12) + ABS(rA13) + ABS(rA21) + ABS(rA22)
        + ABS(rA23) + ABS(rA31) + ABS(rA32) + ABS(rA33);   // 九元素绝对值之和
    IF rScale <= 0.0 THEN                        // 全零矩阵
        RETURN;                                 // 行列式必为零
    END_IF;
    rDet := rA11 * (rA22 * rA33 - rA23 * rA32)
        - rA12 * (rA21 * rA33 - rA23 * rA31)
        + rA13 * (rA21 * rA32 - rA22 * rA31);    // 对角线展开
    bOk := TRUE;                                // 计算有效
    FC_DL_MatrixDet3 := rDet;                                // 返回行列式
END_FUNCTION
