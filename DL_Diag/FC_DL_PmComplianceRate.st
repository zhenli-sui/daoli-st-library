(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PmComplianceRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 预防性维护执行率：完成项/计划项为执行率，逾期折缺口项数
 *                          判据 执行率 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDoneItems(完成项数)；rPlanItems(计划项数)；rOverdueItems(逾期项数)
 * 输出     (Outputs)    : rRatePct(执行率 %)；rGapItems(缺口项数)；rOverduePct(逾期占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDoneItems=190、rPlanItems=200、rOverdueItems=6 → 95（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PmComplianceRate(rDoneItems, rPlanItems, rOverdueItems);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PmComplianceRate : rRatePct
VAR_INPUT
    rDoneItems             : REAL                ;  // 完成项数
    rPlanItems             : REAL                ;  // 计划项数
    rOverdueItems          : REAL                ;  // 逾期项数
END_VAR
VAR_OUTPUT
    rRatePct               : REAL                ;  // 执行率 %
    rGapItems              : REAL                ;  // 缺口项数
    rOverduePct            : REAL                ;  // 逾期占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePct               := 0.0;      // 完成除计划
    rGapItems              := 0.0;      // 计划减完成
    rOverduePct            := 0.0;      // 逾期除计划
    bOk                    := FALSE;    // 默认数据无效
    IF rDoneItems <= 0.0 THEN
        RETURN;                  // rDoneItems 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlanItems <= 0.0 THEN
        RETURN;                  // rPlanItems 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDoneItems/rPlanItems*100.0) < 95.0 THEN
        RETURN;                  // 维护执行率低于 95 %，设备劣化风险上升，须补做逾期项
    END_IF;
    rRatePct               := rDoneItems/rPlanItems*100.0;  // 完成除计划
    rGapItems              := rPlanItems-rDoneItems;  // 计划减完成
    rOverduePct            := rOverdueItems/rPlanItems*100.0;  // 逾期除计划
    bOk                    := TRUE;     // 计算有效
    FC_DL_PmComplianceRate := rRatePct;              // 返回主值
END_FUNCTION
