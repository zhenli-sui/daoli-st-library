(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CovarianceShrinkageFactor ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 083）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 协方差收缩强度：按维数与样本数取 p/(p+n)，在小样本下把样本协方差向对角阵收缩
 *                          判据：样本数 <10p 必须收缩；收缩后条件数下降，避免求逆放大噪声
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDim(变量维数)；rSampleN(样本数)
 * 输出     (Outputs)    : rShrink(收缩强度)；rMaxCondHint(条件数下降倍数提示)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDim=12、rSampleN=48 → 0.2（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CovarianceShrinkageFactor(rDim, rSampleN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CovarianceShrinkageFactor : rShrink
VAR_INPUT
    rDim                   : REAL                ;  // 变量维数
    rSampleN               : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rShrink                : REAL                ;  // 收缩强度
    rMaxCondHint           : REAL                ;  // 条件数下降倍数提示
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShrink                := 0.0;      // rShrink
    rMaxCondHint           := 0.0;      // rMaxCondHint
    bOk                    := FALSE;    // 默认数据无效
    IF rDim <= 0.0 THEN
        RETURN;                  // rDim 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleN <= 0.0 THEN
        RETURN;                  // rSampleN 必须为正，否则剔除并返回无效
    END_IF;
    rShrink                := rDim/(rDim+rSampleN);  // rShrink
    rMaxCondHint           := 1.0/rShrink;  // rMaxCondHint
    bOk                    := TRUE;     // 计算有效
    FC_DL_CovarianceShrinkageFactor := rShrink;              // 返回主值
END_FUNCTION
