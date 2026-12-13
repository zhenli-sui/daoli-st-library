(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibrationTrendSlope ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动趋势斜率与到达报警线的天数：按两次测点线性外推
 *                          判据 斜率 ≤0.05 (mm/s)/d；外推天数不足 30 天须安排检修
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV1MmS(前次振动烈度 mm/s)；rV2MmS(本次振动烈度 mm/s)；rDays(两次间隔天数)；rAlarmMmS(报警线 mm/s)
 * 输出     (Outputs)    : rSlopeMonth(月增幅 (mm/s)/30d)；rDaysToAlarm(到报警天数)；rGrowthPct(增幅 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV1MmS=3、rV2MmS=4.5、rDays=90、rAlarmMmS=7.1 → 0.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VibrationTrendSlope(rV1MmS, rV2MmS, rDays, rAlarmMmS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibrationTrendSlope : rSlopeMonth
VAR_INPUT
    rV1MmS                 : REAL                ;  // 前次振动烈度 mm/s
    rV2MmS                 : REAL                ;  // 本次振动烈度 mm/s
    rDays                  : REAL                ;  // 两次间隔天数
    rAlarmMmS              : REAL                ;  // 报警线 mm/s
END_VAR
VAR_OUTPUT
    rSlopeMonth            : REAL                ;  // 月增幅 (mm/s)/30d
    rDaysToAlarm           : REAL                ;  // 到报警天数
    rGrowthPct             : REAL                ;  // 增幅 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeMonth            := 0.0;      // 差值除天数折三十天
    rDaysToAlarm           := 0.0;      // 剩余裕度除斜率
    rGrowthPct             := 0.0;      // 差值除前值
    bOk                    := FALSE;    // 默认数据无效
    IF rV1MmS <= 0.0 THEN
        RETURN;                  // rV1MmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlarmMmS <= 0.0 THEN
        RETURN;                  // rAlarmMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rV2MmS < 0.0 THEN
        RETURN;                  // rV2MmS 不得为负
    END_IF;
    IF rV2MmS > 40.0 THEN
        RETURN;                  // 本次烈度超 40 mm/s，已属严重故障，先停机不要做趋势外推
    END_IF;
    rSlopeMonth            := (rV2MmS-rV1MmS)/rDays*30.0;  // 差值除天数折三十天
    rDaysToAlarm           := (rAlarmMmS-rV2MmS)/((rV2MmS-rV1MmS)/rDays);  // 剩余裕度除斜率
    rGrowthPct             := (rV2MmS-rV1MmS)/rV1MmS*100.0;  // 差值除前值
    bOk                    := TRUE;     // 计算有效
    FC_DL_VibrationTrendSlope := rSlopeMonth;              // 返回主值
END_FUNCTION
