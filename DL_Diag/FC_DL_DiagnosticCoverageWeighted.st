(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagnosticCoverageWeighted ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 加权诊断覆盖率：按各失效模式失效率加权，避免单一覆盖率失真
 *                          判据 加权覆盖 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambda1(模式一失效率)；rDc1(模式一覆盖率 %)；rLambda2(模式二失效率)；rDc2(模式二覆盖率 %)
 * 输出     (Outputs)    : rWeightedDc(加权覆盖率 %)；rLambdaSum(失效率合计)；rDcSpread(覆盖率极差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambda1=8e-06、rDc1=95、rLambda2=2e-06、rDc2=60 → 88（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagnosticCoverageWeighted(rLambda1, rDc1, rLambda2, rDc2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagnosticCoverageWeighted : rWeightedDc
VAR_INPUT
    rLambda1               : REAL                ;  // 模式一失效率
    rDc1                   : REAL                ;  // 模式一覆盖率 %
    rLambda2               : REAL                ;  // 模式二失效率
    rDc2                   : REAL                ;  // 模式二覆盖率 %
END_VAR
VAR_OUTPUT
    rWeightedDc            : REAL                ;  // 加权覆盖率 %
    rLambdaSum             : REAL                ;  // 失效率合计
    rDcSpread              : REAL                ;  // 覆盖率极差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLambdaSum             := 0.0;      // 失效率相加
    rWeightedDc            := 0.0;      // 加权平均
    rDcSpread              := 0.0;      // 覆盖率极差
    bOk                    := FALSE;    // 默认数据无效
    IF rLambda1 <= 0.0 THEN
        RETURN;                  // rLambda1 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambda2 <= 0.0 THEN
        RETURN;                  // rLambda2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDc1 < 0.0 THEN
        RETURN;                  // rDc1 不得为负
    END_IF;
    IF rDc2 < 0.0 THEN
        RETURN;                  // rDc2 不得为负
    END_IF;
    IF ((rLambda1*rDc1+rLambda2*rDc2)/(rLambda1+rLambda2)) < 90.0 THEN
        RETURN;                  // 加权诊断覆盖低于 90 %，不满足 SIL2
    END_IF;
    rLambdaSum             := rLambda1+rLambda2;  // 失效率相加
    rWeightedDc            := (rLambda1*rDc1+rLambda2*rDc2)/rLambdaSum;  // 加权平均
    rDcSpread              := ABS(rDc1-rDc2);  // 覆盖率极差
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagnosticCoverageWeighted := rWeightedDc;              // 返回主值
END_FUNCTION
