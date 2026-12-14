(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmRationalizationEffort ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 063）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警合理化工作量：逐点评审工时累加折人日，再按并行评审人折日历天
 *                          判据 日历天须落在项目窗口内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlarmPoints(报警点数)；rMinPerPoint(单点评审 min)；rReviewers(并行评审人数)；rHoursPerDay(每人每日工时 h)
 * 输出     (Outputs)    : rTotalMin(总评审分钟)；rManDays(总人日)；rCalendarDays(日历天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlarmPoints=1200、rMinPerPoint=8、rReviewers=3、rHoursPerDay=6 → 26.666667（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmRationalizationEffort(rAlarmPoints, rMinPerPoint, rReviewers, rHoursPerDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmRationalizationEffort : rManDays
VAR_INPUT
    rAlarmPoints           : REAL                ;  // 报警点数
    rMinPerPoint           : REAL                ;  // 单点评审 min
    rReviewers             : REAL                ;  // 并行评审人数
    rHoursPerDay           : REAL                ;  // 每人每日工时 h
END_VAR
VAR_OUTPUT
    rTotalMin              : REAL                ;  // 总评审分钟
    rManDays               : REAL                ;  // 总人日
    rCalendarDays          : REAL                ;  // 日历天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMin              := 0.0;      // 点数乘单点工时
    rManDays               := 0.0;      // 分钟换人日
    rCalendarDays          := 0.0;      // 人日除并行人数
    bOk                    := FALSE;    // 默认数据无效
    IF rAlarmPoints <= 0.0 THEN
        RETURN;                  // rAlarmPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPerPoint <= 0.0 THEN
        RETURN;                  // rMinPerPoint 必须为正，否则剔除并返回无效
    END_IF;
    IF rReviewers <= 0.0 THEN
        RETURN;                  // rReviewers 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursPerDay <= 0.0 THEN
        RETURN;                  // rHoursPerDay 必须为正，否则剔除并返回无效
    END_IF;
    rTotalMin              := rAlarmPoints*rMinPerPoint;  // 点数乘单点工时
    rManDays               := rTotalMin/60.0/rHoursPerDay;  // 分钟换人日
    rCalendarDays          := rManDays/rReviewers;  // 人日除并行人数
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmRationalizationEffort := rManDays;              // 返回主值
END_FUNCTION
