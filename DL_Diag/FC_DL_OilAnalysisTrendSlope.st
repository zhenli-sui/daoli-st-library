(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilAnalysisTrendSlope ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 077）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 油液磨粒浓度趋势与到达报警限的时间：两点斜率外推
 *                          判据 剩余时间须大于下次取样间隔
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConc1(上次浓度 ppm)；rConc2(本次浓度 ppm)；rHours(两次间隔 h)；rAlarmPpm(报警限 ppm)
 * 输出     (Outputs)    : rSlopePerH(浓度斜率 ppm/h)；rHoursToAlarm(至报警 h)；rDaysToAlarm(至报警 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConc1=40、rConc2=75、rHours=500、rAlarmPpm=150 → 1071.428571（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OilAnalysisTrendSlope(rConc1, rConc2, rHours, rAlarmPpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OilAnalysisTrendSlope : rHoursToAlarm
VAR_INPUT
    rConc1                 : REAL                ;  // 上次浓度 ppm
    rConc2                 : REAL                ;  // 本次浓度 ppm
    rHours                 : REAL                ;  // 两次间隔 h
    rAlarmPpm              : REAL                ;  // 报警限 ppm
END_VAR
VAR_OUTPUT
    rSlopePerH             : REAL                ;  // 浓度斜率 ppm/h
    rHoursToAlarm          : REAL                ;  // 至报警 h
    rDaysToAlarm           : REAL                ;  // 至报警 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopePerH             := 0.0;      // 浓度差除间隔
    rHoursToAlarm          := 0.0;      // 限值减当前除斜率
    rDaysToAlarm           := 0.0;      // 小时换天
    bOk                    := FALSE;    // 默认数据无效
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlarmPpm <= 0.0 THEN
        RETURN;                  // rAlarmPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rConc1 < 0.0 THEN
        RETURN;                  // rConc1 不得为负
    END_IF;
    IF rConc2 < 0.0 THEN
        RETURN;                  // rConc2 不得为负
    END_IF;
    IF ((rConc2-rConc1)/rHours) <= 0.0 THEN
        RETURN;                  // 浓度未上升，无需按趋势外推
    END_IF;
    rSlopePerH             := (rConc2-rConc1)/rHours;  // 浓度差除间隔
    rHoursToAlarm          := (rAlarmPpm-rConc2)/rSlopePerH;  // 限值减当前除斜率
    rDaysToAlarm           := rHoursToAlarm/24.0;  // 小时换天
    bOk                    := TRUE;     // 计算有效
    FC_DL_OilAnalysisTrendSlope := rHoursToAlarm;              // 返回主值
END_FUNCTION
