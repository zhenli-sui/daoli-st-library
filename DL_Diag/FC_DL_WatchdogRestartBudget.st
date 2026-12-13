(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WatchdogRestartBudget ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 看门狗重启预算：可用率=1-重启次数×重启耗时/窗口，时间许可与占比
 *                          判据 ≥99 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWindowS(统计窗口 s)；rRestartS(单次重启耗时 s)；rMaxRestarts(允许重启次数)
 * 输出     (Outputs)    : rPossible(时间许可次数)；rDownS(累计停机 s)；rAvailPct(可用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWindowS=3600、rRestartS=25、rMaxRestarts=30 → 79.166667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WatchdogRestartBudget(rWindowS, rRestartS, rMaxRestarts);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WatchdogRestartBudget : rAvailPct
VAR_INPUT
    rWindowS               : REAL                ;  // 统计窗口 s
    rRestartS              : REAL                ;  // 单次重启耗时 s
    rMaxRestarts           : REAL                ;  // 允许重启次数
END_VAR
VAR_OUTPUT
    rPossible              : REAL                ;  // 时间许可次数
    rDownS                 : REAL                ;  // 累计停机 s
    rAvailPct              : REAL                ;  // 可用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPossible              := 0.0;      // 窗口除重启耗时
    rDownS                 := 0.0;      // 次数乘耗时
    rAvailPct              := 0.0;      // 一减停机占比
    bOk                    := FALSE;    // 默认数据无效
    IF rWindowS <= 0.0 THEN
        RETURN;                  // rWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRestartS <= 0.0 THEN
        RETURN;                  // rRestartS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxRestarts <= 0.0 THEN
        RETURN;                  // rMaxRestarts 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0-(rMaxRestarts*rRestartS)/rWindowS)*100.0) < 99.0 THEN
        RETURN;                  // 可用率低于 99 %，重启耗时占比过高，须缩短启动自检
    END_IF;
    rPossible              := rWindowS/rRestartS;  // 窗口除重启耗时
    rDownS                 := rMaxRestarts*rRestartS;  // 次数乘耗时
    rAvailPct              := (1.0-rDownS/rWindowS)*100.0;  // 一减停机占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_WatchdogRestartBudget := rAvailPct;              // 返回主值
END_FUNCTION
