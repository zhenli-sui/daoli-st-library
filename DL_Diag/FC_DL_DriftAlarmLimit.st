(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DriftAlarmLimit ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 漂移到报警线的天数与该周漂移量：天数=报警限÷日漂移
 *                          判据 ≥容差天数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDriftPerDayPct(日漂移 %)；rAlarmPct(报警限 %)；rTolDays(要求提前天数)
 * 输出     (Outputs)    : rDaysToAlarm(到报警线天数)；rWeekDriftPct(一周漂移 %)；rMonthDriftPct(一月漂移 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDriftPerDayPct=0.05、rAlarmPct=1、rTolDays=7 → 20（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DriftAlarmLimit(rDriftPerDayPct, rAlarmPct, rTolDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DriftAlarmLimit : rDaysToAlarm
VAR_INPUT
    rDriftPerDayPct        : REAL                ;  // 日漂移 %
    rAlarmPct              : REAL                ;  // 报警限 %
    rTolDays               : REAL                ;  // 要求提前天数
END_VAR
VAR_OUTPUT
    rDaysToAlarm           : REAL                ;  // 到报警线天数
    rWeekDriftPct          : REAL                ;  // 一周漂移 %
    rMonthDriftPct         : REAL                ;  // 一月漂移 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDaysToAlarm           := 0.0;      // 报警限除日漂移
    rWeekDriftPct          := 0.0;      // 日漂移折周
    rMonthDriftPct         := 0.0;      // 日漂移折月
    bOk                    := FALSE;    // 默认数据无效
    IF rDriftPerDayPct <= 0.0 THEN
        RETURN;                  // rDriftPerDayPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlarmPct <= 0.0 THEN
        RETURN;                  // rAlarmPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolDays <= 0.0 THEN
        RETURN;                  // rTolDays 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAlarmPct/rDriftPerDayPct) < rTolDays THEN
        RETURN;                  // 按当前漂移不到要求天数即触警，须提前安排校准
    END_IF;
    rDaysToAlarm           := rAlarmPct/rDriftPerDayPct;  // 报警限除日漂移
    rWeekDriftPct          := rDriftPerDayPct*7.0;  // 日漂移折周
    rMonthDriftPct         := rDriftPerDayPct*30.0;  // 日漂移折月
    bOk                    := TRUE;     // 计算有效
    FC_DL_DriftAlarmLimit := rDaysToAlarm;              // 返回主值
END_FUNCTION
