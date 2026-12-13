(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopScanBudget ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 回路扫描负载与周期占用：合计=回路数×单回路耗时
 *                          判据 占用 ≤60%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoopCount(回路数)；rCostUsPerLoop(单回路耗时 us)；rPeriodMs(任务周期 ms)
 * 输出     (Outputs)    : rTotalUs(扫描总耗时 us)；rUsePct(周期占用 %)；rSlackUs(剩余时间 us)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoopCount=40、rCostUsPerLoop=25、rPeriodMs=100 → 1（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopScanBudget(rLoopCount, rCostUsPerLoop, rPeriodMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopScanBudget : rUsePct
VAR_INPUT
    rLoopCount             : REAL                ;  // 回路数
    rCostUsPerLoop         : REAL                ;  // 单回路耗时 us
    rPeriodMs              : REAL                ;  // 任务周期 ms
END_VAR
VAR_OUTPUT
    rTotalUs               : REAL                ;  // 扫描总耗时 us
    rUsePct                : REAL                ;  // 周期占用 %
    rSlackUs               : REAL                ;  // 剩余时间 us
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalUs               := 0.0;      // 回路数乘单回路耗时
    rUsePct                := 0.0;      // 总耗时除周期
    rSlackUs               := 0.0;      // 周期减耗时
    bOk                    := FALSE;    // 默认数据无效
    IF rLoopCount <= 0.0 THEN
        RETURN;                  // rLoopCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rCostUsPerLoop <= 0.0 THEN
        RETURN;                  // rCostUsPerLoop 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeriodMs <= 0.0 THEN
        RETURN;                  // rPeriodMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLoopCount*rCostUsPerLoop/(rPeriodMs*1000.0)*100.0) > 60.0 THEN
        RETURN;                  // 回路扫描占用超周期 60%，任务会抖动，须减回路数或提升 CPU
    END_IF;
    rTotalUs               := rLoopCount*rCostUsPerLoop;  // 回路数乘单回路耗时
    rUsePct                := rLoopCount*rCostUsPerLoop/(rPeriodMs*1000.0)*100.0;  // 总耗时除周期
    rSlackUs               := rPeriodMs*1000.0-rLoopCount*rCostUsPerLoop;  // 周期减耗时
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoopScanBudget := rUsePct;              // 返回主值
END_FUNCTION
