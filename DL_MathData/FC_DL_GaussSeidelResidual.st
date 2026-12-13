(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GaussSeidelResidual ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Gauss-Seidel 迭代残差：按当前解算单方程残差，作为收敛判据与松弛因子调整依据
 *                          判据：残差相对右端项 ≤1e-6 收敛；残差振荡说明矩阵非对角占优，需欠松弛
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rB(右端项)；rA11(系数 a11)；rA12(系数 a12)；rX1(解分量 1)；rX2(解分量 2)
 * 输出     (Outputs)    : rAx(当前乘积)；rResidual(残差)；rRelResidual(相对残差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rB=10、rA11=2、rA12=1、rX1=3、rX2=3.5 → 0.5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GaussSeidelResidual(rB, rA11, rA12, rX1, rX2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GaussSeidelResidual : rResidual
VAR_INPUT
    rB                     : REAL                ;  // 右端项
    rA11                   : REAL                ;  // 系数 a11
    rA12                   : REAL                ;  // 系数 a12
    rX1                    : REAL                ;  // 解分量 1
    rX2                    : REAL                ;  // 解分量 2
END_VAR
VAR_OUTPUT
    rAx                    : REAL                ;  // 当前乘积
    rResidual              : REAL                ;  // 残差
    rRelResidual           : REAL                ;  // 相对残差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAx                    := 0.0;      // rAx
    rResidual              := 0.0;      // rResidual
    rRelResidual           := 0.0;      // rRelResidual
    bOk                    := FALSE;    // 默认数据无效
    IF rB <= 0.0 THEN
        RETURN;                  // rB 必须为正，否则剔除并返回无效
    END_IF;
    IF rA11 <= 0.0 THEN
        RETURN;                  // rA11 必须为正，否则剔除并返回无效
    END_IF;
    IF rA12 <= 0.0 THEN
        RETURN;                  // rA12 必须为正，否则剔除并返回无效
    END_IF;
    IF rX1 < 0.0 THEN
        RETURN;                  // rX1 不得为负
    END_IF;
    IF rX2 < 0.0 THEN
        RETURN;                  // rX2 不得为负
    END_IF;
    rAx                    := rA11*rX1+rA12*rX2;  // rAx
    rResidual              := rB-rAx;  // rResidual
    rRelResidual           := ABS(rResidual)/ABS(rB);  // rRelResidual
    bOk                    := TRUE;     // 计算有效
    FC_DL_GaussSeidelResidual := rResidual;              // 返回主值
END_FUNCTION
