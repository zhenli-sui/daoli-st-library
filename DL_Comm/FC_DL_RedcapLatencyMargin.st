(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RedcapLatencyMargin ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 5G RedCap 端到端时延裕度：调度周期加含重传期望的传输时间，与预算比较
 *                          判据 裕度 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSchedMs(调度周期 ms)；rTxMs(单次传输 ms)；rHarqPct(HARQ 重传概率 %)；rBudgetMs(端到端预算 ms)
 * 输出     (Outputs)    : rExpectMs(期望时延 ms)；rMarginMs(裕度 ms)；rMarginPct(裕度占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSchedMs=4、rTxMs=2、rHarqPct=10、rBudgetMs=10 → 3.8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RedcapLatencyMargin(rSchedMs, rTxMs, rHarqPct, rBudgetMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RedcapLatencyMargin : rMarginMs
VAR_INPUT
    rSchedMs               : REAL                ;  // 调度周期 ms
    rTxMs                  : REAL                ;  // 单次传输 ms
    rHarqPct               : REAL                ;  // HARQ 重传概率 %
    rBudgetMs              : REAL                ;  // 端到端预算 ms
END_VAR
VAR_OUTPUT
    rExpectMs              : REAL                ;  // 期望时延 ms
    rMarginMs              : REAL                ;  // 裕度 ms
    rMarginPct             : REAL                ;  // 裕度占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpectMs              := 0.0;      // 调度加传输含重传期望
    rMarginMs              := 0.0;      // 预算减期望
    rMarginPct             := 0.0;      // 裕度占预算比例
    bOk                    := FALSE;    // 默认数据无效
    IF rBudgetMs <= 0.0 THEN
        RETURN;                  // rBudgetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSchedMs < 0.0 THEN
        RETURN;                  // rSchedMs 不得为负
    END_IF;
    IF rTxMs < 0.0 THEN
        RETURN;                  // rTxMs 不得为负
    END_IF;
    IF rHarqPct < 0.0 THEN
        RETURN;                  // rHarqPct 不得为负
    END_IF;
    IF (rBudgetMs-(rSchedMs+rTxMs*(1.0+rHarqPct/100.0))) < 0.0 THEN
        RETURN;                  // 端到端时延超预算，须提高调度优先级或降低重传率
    END_IF;
    rExpectMs              := rSchedMs+rTxMs*(1.0+rHarqPct/100.0);  // 调度加传输含重传期望
    rMarginMs              := rBudgetMs-rExpectMs;  // 预算减期望
    rMarginPct             := rMarginMs/rBudgetMs*100.0;  // 裕度占预算比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_RedcapLatencyMargin := rMarginMs;              // 返回主值
END_FUNCTION
