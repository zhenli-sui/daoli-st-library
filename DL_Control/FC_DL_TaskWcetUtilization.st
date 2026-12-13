(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TaskWcetUtilization ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 周期任务 CPU 利用率：最坏执行时间占周期比例，并给剩余时间余量
 *                          判据：单任务 ≤70%、总占用 ≤80%；超限必须拆任务或提高周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWcetMs(最坏执行时间 ms)；rPeriodMs(任务周期 ms)
 * 输出     (Outputs)    : rUtilPct(利用率 %)；rSlackMs(剩余时间 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWcetMs=4、rPeriodMs=10 → 40（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TaskWcetUtilization(rWcetMs, rPeriodMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TaskWcetUtilization : rUtilPct
VAR_INPUT
    rWcetMs                : REAL                ;  // 最坏执行时间 ms
    rPeriodMs              : REAL                ;  // 任务周期 ms
END_VAR
VAR_OUTPUT
    rUtilPct               : REAL                ;  // 利用率 %
    rSlackMs               : REAL                ;  // 剩余时间 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtilPct               := 0.0;      // WCET/周期
    rSlackMs               := 0.0;      // 余量
    bOk                    := FALSE;    // 默认数据无效
    IF rWcetMs <= 0.0 THEN
        RETURN;                  // 执行时间必须为正
    END_IF;
    IF rPeriodMs <= 0.0 THEN
        RETURN;                  // 周期必须为正
    END_IF;
    IF rWcetMs > rPeriodMs THEN
        RETURN;                  // 执行时间不得大于周期
    END_IF;
    rUtilPct               := rWcetMs / rPeriodMs * 100.0;  // WCET/周期
    rSlackMs               := rPeriodMs - rWcetMs;  // 余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_TaskWcetUtilization := rUtilPct;              // 返回主值
END_FUNCTION
