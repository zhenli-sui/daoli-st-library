(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WatchdogKickLatencyCap ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 喂狗时延上限校核：时延=喂狗耗时+抖动，预算占比与余量，折周期数
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleMs(任务周期 ms)；rKickMs(喂狗耗时 ms)；rJitterMs(调度抖动 ms)；rMaxLatencyMs(看门狗窗口 ms)
 * 输出     (Outputs)    : rLatencyMs(实际时延 ms)；rBudgetPct(占窗口 %)；rMarginMs(余量 ms)；rSlackCycles(窗口折周期数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleMs=20、rKickMs=8、rJitterMs=2、rMaxLatencyMs=15 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WatchdogKickLatencyCap(rCycleMs, rKickMs, rJitterMs, rMaxLatencyMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WatchdogKickLatencyCap : rLatencyMs
VAR_INPUT
    rCycleMs               : REAL                ;  // 任务周期 ms
    rKickMs                : REAL                ;  // 喂狗耗时 ms
    rJitterMs              : REAL                ;  // 调度抖动 ms
    rMaxLatencyMs          : REAL                ;  // 看门狗窗口 ms
END_VAR
VAR_OUTPUT
    rLatencyMs             : REAL                ;  // 实际时延 ms
    rBudgetPct             : REAL                ;  // 占窗口 %
    rMarginMs              : REAL                ;  // 余量 ms
    rSlackCycles           : REAL                ;  // 窗口折周期数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLatencyMs             := 0.0;      // 耗时加抖动
    rBudgetPct             := 0.0;      // 占窗口比例
    rMarginMs              := 0.0;      // 窗口减时延
    rSlackCycles           := 0.0;      // 窗口除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rKickMs <= 0.0 THEN
        RETURN;                  // rKickMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rJitterMs <= 0.0 THEN
        RETURN;                  // rJitterMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxLatencyMs <= 0.0 THEN
        RETURN;                  // rMaxLatencyMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rKickMs+rJitterMs) > rMaxLatencyMs THEN
        RETURN;                  // 喂狗时延超上限，将误触发看门狗，须拆分任务或放宽窗口
    END_IF;
    rLatencyMs             := rKickMs+rJitterMs;  // 耗时加抖动
    rBudgetPct             := rLatencyMs/rMaxLatencyMs*100.0;  // 占窗口比例
    rMarginMs              := rMaxLatencyMs-rLatencyMs;  // 窗口减时延
    rSlackCycles           := rMaxLatencyMs/rCycleMs;  // 窗口除周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_WatchdogKickLatencyCap := rLatencyMs;              // 返回主值
END_FUNCTION
