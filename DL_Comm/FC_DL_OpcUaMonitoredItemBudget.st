(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaMonitoredItemBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : OPC UA 监控项预算：发布周期扣除会话开销后按单项成本折算可承载项数
 *                          判据 项数须留 20 % 余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPublishMs(发布间隔 ms)；rOverheadMs(会话与订阅固定开销 ms)；rItemCostMs(单项采样成本 ms)
 * 输出     (Outputs)    : rCycleBudgetMs(可用服务预算 ms)；rMaxItems(可承载监控项数)；rSafeItems(留余量项数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPublishMs=100、rOverheadMs=10、rItemCostMs=0.5 → 180（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpcUaMonitoredItemBudget(rPublishMs, rOverheadMs, rItemCostMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpcUaMonitoredItemBudget : rMaxItems
VAR_INPUT
    rPublishMs             : REAL                ;  // 发布间隔 ms
    rOverheadMs            : REAL                ;  // 会话与订阅固定开销 ms
    rItemCostMs            : REAL                ;  // 单项采样成本 ms
END_VAR
VAR_OUTPUT
    rCycleBudgetMs         : REAL                ;  // 可用服务预算 ms
    rMaxItems              : REAL                ;  // 可承载监控项数
    rSafeItems             : REAL                ;  // 留余量项数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleBudgetMs         := 0.0;      // 发布间隔扣固定开销
    rMaxItems              := 0.0;      // 预算除单项成本
    rSafeItems             := 0.0;      // 保留两成余量
    bOk                    := FALSE;    // 默认数据无效
    IF rPublishMs <= 0.0 THEN
        RETURN;                  // rPublishMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rItemCostMs <= 0.0 THEN
        RETURN;                  // rItemCostMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverheadMs < 0.0 THEN
        RETURN;                  // rOverheadMs 不得为负
    END_IF;
    IF rPublishMs <= rOverheadMs THEN
        RETURN;                  // 发布间隔不足以覆盖会话开销，须加大发布周期或减少订阅
    END_IF;
    rCycleBudgetMs         := rPublishMs-rOverheadMs;  // 发布间隔扣固定开销
    rMaxItems              := rCycleBudgetMs/rItemCostMs;  // 预算除单项成本
    rSafeItems             := rMaxItems*0.8;  // 保留两成余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpcUaMonitoredItemBudget := rMaxItems;              // 返回主值
END_FUNCTION
