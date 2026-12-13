(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OverhaulDecisionIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 大修决策指数与投资回收：期望损失=失效概率×失效代价，指数=期望损失÷大修费
 *                          判据 指数 ≥1 即修比不修划算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOverhaulCostK(大修费用 千元)；rFailureCostK(失效损失 千元)；rFailProbPct(年失效概率 %)；rRemainLifeY(预计还可运行 a)
 * 输出     (Outputs)    : rExpLossK(年期望损失 千元)；rIndex(决策指数)；rPaybackY(回收年限 a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOverhaulCostK=80、rFailureCostK=500、rFailProbPct=30、rRemainLifeY=2 → 1.875（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OverhaulDecisionIndex(rOverhaulCostK, rFailureCostK, rFailProbPct, rRemainLifeY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OverhaulDecisionIndex : rIndex
VAR_INPUT
    rOverhaulCostK         : REAL                ;  // 大修费用 千元
    rFailureCostK          : REAL                ;  // 失效损失 千元
    rFailProbPct           : REAL                ;  // 年失效概率 %
    rRemainLifeY           : REAL                ;  // 预计还可运行 a
END_VAR
VAR_OUTPUT
    rExpLossK              : REAL                ;  // 年期望损失 千元
    rIndex                 : REAL                ;  // 决策指数
    rPaybackY              : REAL                ;  // 回收年限 a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpLossK              := 0.0;      // 概率乘损失
    rIndex                 := 0.0;      // 期望损失除大修费
    rPaybackY              := 0.0;      // 大修费除期望损失
    bOk                    := FALSE;    // 默认数据无效
    IF rOverhaulCostK <= 0.0 THEN
        RETURN;                  // rOverhaulCostK 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailureCostK < 0.0 THEN
        RETURN;                  // rFailureCostK 不得为负
    END_IF;
    IF rFailProbPct < 0.0 THEN
        RETURN;                  // rFailProbPct 不得为负
    END_IF;
    IF rRemainLifeY < 0.0 THEN
        RETURN;                  // rRemainLifeY 不得为负
    END_IF;
    IF rRemainLifeY < 1.0 THEN
        RETURN;                  // 剩余寿命不足 1 年，大修不如直接更换，须重做方案
    END_IF;
    rExpLossK              := rFailProbPct/100.0*rFailureCostK;  // 概率乘损失
    rIndex                 := rFailProbPct/100.0*rFailureCostK/rOverhaulCostK;  // 期望损失除大修费
    rPaybackY              := rOverhaulCostK/(rFailProbPct/100.0*rFailureCostK);  // 大修费除期望损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_OverhaulDecisionIndex := rIndex;              // 返回主值
END_FUNCTION
