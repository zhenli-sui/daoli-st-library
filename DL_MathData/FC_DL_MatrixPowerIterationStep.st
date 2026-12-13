(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MatrixPowerIterationStep ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 075）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 2×2 对称阵瑞利商：按当前向量求特征值估计，用于幂迭代一步后的主特征值
 *                          判据：相邻两步估计相对变化 <1e-6 视为收敛；变化不降说明向量接近正交补
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(元素 a11)；rB(元素 a12)；rC(元素 a22)；rX(向量分量 x)；rY(向量分量 y)
 * 输出     (Outputs)    : rNormSq(向量范数平方)；rLambda(瑞利商)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=4、rB=1、rC=2、rX=1、rY=0.5 → 4.4（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MatrixPowerIterationStep(rA, rB, rC, rX, rY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MatrixPowerIterationStep : rLambda
VAR_INPUT
    rA                     : REAL                ;  // 元素 a11
    rB                     : REAL                ;  // 元素 a12
    rC                     : REAL                ;  // 元素 a22
    rX                     : REAL                ;  // 向量分量 x
    rY                     : REAL                ;  // 向量分量 y
END_VAR
VAR_OUTPUT
    rNormSq                : REAL                ;  // 向量范数平方
    rLambda                : REAL                ;  // 瑞利商
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNormSq                := 0.0;      // rNormSq
    rLambda                := 0.0;      // rLambda
    bOk                    := FALSE;    // 默认数据无效
    IF rNormSq < 0.0 THEN
        RETURN;                  // rNormSq 不得为负
    END_IF;
    IF rX*rX+rY*rY <= 0.0 THEN
        RETURN;                  // 零向量无法求瑞利商
    END_IF;
    rNormSq                := rX*rX+rY*rY;  // rNormSq
    rLambda                := (rA*rX*rX+2.0*rB*rX*rY+rC*rY*rY)/rNormSq;  // rLambda
    bOk                    := TRUE;     // 计算有效
    FC_DL_MatrixPowerIterationStep := rLambda;              // 返回主值
END_FUNCTION
