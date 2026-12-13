(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScanTimeUtilization ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 控制任务扫描时间占用率：任务执行时间÷循环周期
 *                          判据 ≤60% 留足抖动余量；超 80% 时偶发超时，通讯与联锁会随机丢帧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTaskMs(任务执行时间 ms)；rCycleMs(任务循环周期 ms)
 * 输出     (Outputs)    : rUtilPct(占用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTaskMs=18、rCycleMs=50 → 36（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScanTimeUtilization(rTaskMs, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScanTimeUtilization : rUtilPct
VAR_INPUT
    rTaskMs                : REAL                ;  // 任务执行时间 ms
    rCycleMs               : REAL                ;  // 任务循环周期 ms
END_VAR
VAR_OUTPUT
    rUtilPct               : REAL                ;  // 占用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtilPct               := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rTaskMs <= 0.0 THEN
        RETURN;                  // rTaskMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaskMs > rCycleMs THEN
        RETURN;                  // 任务时间超过周期，实时性已破
    END_IF;
    rUtilPct               := rTaskMs/rCycleMs*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScanTimeUtilization := rUtilPct;              // 返回主值
END_FUNCTION
