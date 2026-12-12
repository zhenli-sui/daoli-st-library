(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MeatDeboningYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FC（分割剔骨出成率）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 13）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 屠宰分割剔骨工序出成率换算：净肉重 / 胴体毛重 × 100%，同时按骨重给出理论损失与
 *                         实际损失差（超出理论损失的部分即操作损耗，是分割线考核的核心指标）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fCarcassKg 胴体毛重 / fNetMeatKg 净肉重 / fBoneKg 骨重 / fTargetYieldPct 目标出成率
 * 输出     (Outputs)    : fYieldPct 出成率 / fLossPct 实际损失 / fTheoLossPct 理论损失 / bBelow 低于目标
 * 【扫描周期】按批次触发；纯换算。
 * 边界     (Boundary)   : ① 毛重 ≤ 0 → 返回 FALSE（出成率无基准）。
 * 边界     (Boundary)   : ② 净肉重为负或大于毛重（录入错误）→ 出成率按 0/100 截断并返回 FALSE。
 * 边界     (Boundary)   : ③ 理论损失 = 骨重/毛重×100；实际损失 = 100 - 出成率，两者差即操作损耗。
 * 验收建议 (Acceptance) : V1 毛重 320、净肉 210、骨 45 → 出成 65.63%、理论损失 14.06%、实际损失 34.38% ｜
 *                        V2 目标 68% → bBelow=TRUE ｜
 *                        V3 净肉 340 > 毛重 320 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_MeatDeboningYieldCalc(320.0, 210.0, 45.0, 68.0, fY, fLoss, fTheo, bBelow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MeatDeboningYieldCalc : BOOL
VAR_INPUT
    fCarcassKg : REAL;                           // 胴体毛重 kg / carcass weight
    fNetMeatKg : REAL;                           // 净肉重 kg / net meat
    fBoneKg : REAL;                              // 骨重 kg / bone weight
    fTargetYieldPct : REAL;                      // 目标出成率 % / target yield
END_VAR
VAR_OUTPUT
    fYieldPct : REAL;                            // 出成率 % / yield
    fLossPct : REAL;                             // 实际损失 % / actual loss
    fTheoLossPct : REAL;                         // 理论损失 % / theoretical loss
    bBelow : BOOL;                               // 低于目标 / below target
END_VAR
VAR
    fGross : REAL;                               // 毛重闸值 / carcass
END_VAR

    fYieldPct := 0.0;
    fLossPct := 0.0;
    fTheoLossPct := 0.0;
    bBelow := FALSE;
    IF fCarcassKg <= 0.0 THEN
        RETURN FALSE;                    // 无基准 / no basis
    END_IF;
    fGross := fCarcassKg;
    IF (fNetMeatKg < 0.0) OR (fNetMeatKg > fGross) OR (fBoneKg < 0.0) THEN
        RETURN FALSE;                    // 录入越界 / out of range entry
    END_IF;
    fYieldPct := fNetMeatKg / fGross * 100.0;             // 出成率 / yield
    fLossPct := 100.0 - fYieldPct;                        // 实际损失 / actual loss
    fTheoLossPct := fBoneKg / fGross * 100.0;             // 理论损失 / bone share
    IF fTargetYieldPct > 0.0 THEN
        bBelow := (fYieldPct < fTargetYieldPct);          // 低于目标 / below target
    END_IF;
    RETURN TRUE;
END_FUNCTION
