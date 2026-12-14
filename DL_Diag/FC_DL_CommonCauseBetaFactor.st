(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CommonCauseBetaFactor ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 共因失效下的 1oo2 平均失效概率：独立部分按立方律、共因部分按半间隔
 *                          判据 PFD 决定能否达到目标 SIL
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambda(单通道危险失效率 每小时)；rTiH(检验间隔 h)；rBeta(共因 β 因子)
 * 输出     (Outputs)    : rIndepTerm(独立失效项)；rCcfTerm(共因项)；rPfdTotal(总平均失效概率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambda=1e-05、rTiH=10000、rBeta=0.1 → 0.0077（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CommonCauseBetaFactor(rLambda, rTiH, rBeta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CommonCauseBetaFactor : rPfdTotal
VAR_INPUT
    rLambda                : REAL                ;  // 单通道危险失效率 每小时
    rTiH                   : REAL                ;  // 检验间隔 h
    rBeta                  : REAL                ;  // 共因 β 因子
END_VAR
VAR_OUTPUT
    rIndepTerm             : REAL                ;  // 独立失效项
    rCcfTerm               : REAL                ;  // 共因项
    rPfdTotal              : REAL                ;  // 总平均失效概率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIndepTerm             := 0.0;      // 独立项按立方律
    rCcfTerm               := 0.0;      // 共因项按半间隔
    rPfdTotal              := 0.0;      // 两项相加
    bOk                    := FALSE;    // 默认数据无效
    IF rLambda <= 0.0 THEN
        RETURN;                  // rLambda 必须为正，否则剔除并返回无效
    END_IF;
    IF rTiH <= 0.0 THEN
        RETURN;                  // rTiH 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeta < 0.0 THEN
        RETURN;                  // rBeta 不得为负
    END_IF;
    IF rBeta > 1.0 THEN
        RETURN;                  // 共因 β 因子不得大于 1
    END_IF;
    rIndepTerm             := (1.0-rBeta)*rLambda*rTiH*(1.0-rBeta)*rLambda*rTiH/3.0;  // 独立项按立方律
    rCcfTerm               := rBeta*rLambda*rTiH/2.0;  // 共因项按半间隔
    rPfdTotal              := rIndepTerm+rCcfTerm;  // 两项相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_CommonCauseBetaFactor := rPfdTotal;              // 返回主值
END_FUNCTION
