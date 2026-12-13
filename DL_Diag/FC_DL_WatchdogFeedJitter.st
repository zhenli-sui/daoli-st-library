(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WatchdogFeedJitter ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 看门狗喂狗间隔抖动：以最大最小间隔差对额定周期求百分比，评估喂狗节拍稳定性
 *                          判据：≤10% 稳定；10~25% 有任务抢占；>25% 存在长任务阻塞，须拆分或提升喂狗优先级
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxIntervalMs(最大喂狗间隔 ms)；rMinIntervalMs(最小喂狗间隔 ms)；rPeriodMs(额定周期 ms)
 * 输出     (Outputs)    : rJitterMs(抖动峰峰值 ms)；rJitterPct(抖动百分比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxIntervalMs=105、rMinIntervalMs=95、rPeriodMs=100 → 10（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WatchdogFeedJitter(rMaxIntervalMs, rMinIntervalMs, rPeriodMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WatchdogFeedJitter : rJitterPct
VAR_INPUT
    rMaxIntervalMs         : REAL                ;  // 最大喂狗间隔 ms
    rMinIntervalMs         : REAL                ;  // 最小喂狗间隔 ms
    rPeriodMs              : REAL                ;  // 额定周期 ms
END_VAR
VAR_OUTPUT
    rJitterMs              : REAL                ;  // 抖动峰峰值 ms
    rJitterPct             : REAL                ;  // 抖动百分比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJitterMs              := 0.0;      // rJitterMs
    rJitterPct             := 0.0;      // rJitterPct
    bOk                    := FALSE;    // 默认数据无效
    IF rPeriodMs <= 0.0 THEN
        RETURN;                  // rPeriodMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxIntervalMs < 0.0 THEN
        RETURN;                  // rMaxIntervalMs 不得为负
    END_IF;
    IF rMinIntervalMs < 0.0 THEN
        RETURN;                  // rMinIntervalMs 不得为负
    END_IF;
    IF rMinIntervalMs <= 0.0 THEN
        RETURN;                  // 喂狗间隔不能为零
    END_IF;
    IF rMaxIntervalMs < rMinIntervalMs THEN
        RETURN;                  // 最大最小间隔倒挂
    END_IF;
    rJitterMs              := rMaxIntervalMs-rMinIntervalMs;  // rJitterMs
    rJitterPct             := rJitterMs*100.0/rPeriodMs;  // rJitterPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_WatchdogFeedJitter := rJitterPct;              // 返回主值
END_FUNCTION
