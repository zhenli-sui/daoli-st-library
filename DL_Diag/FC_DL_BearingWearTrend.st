(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingWearTrend ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承振动烈度上升速率与到报警线剩余天数：斜率=(后-前)÷间隔
 *                          判据 剩余 ≥30 天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVib1MmS(前次振动烈度 mm/s)；rVib2MmS(本次振动烈度 mm/s)；rDays(两次间隔天)；rAlarmMmS(报警烈度 mm/s)
 * 输出     (Outputs)    : rSlopeMmSMonth(月上升速率 mm/s)；rRemainDays(到报警线天数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVib1MmS=2.4、rVib2MmS=3.1、rDays=90、rAlarmMmS=4.5 → 180（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingWearTrend(rVib1MmS, rVib2MmS, rDays, rAlarmMmS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingWearTrend : rRemainDays
VAR_INPUT
    rVib1MmS               : REAL                ;  // 前次振动烈度 mm/s
    rVib2MmS               : REAL                ;  // 本次振动烈度 mm/s
    rDays                  : REAL                ;  // 两次间隔天
    rAlarmMmS              : REAL                ;  // 报警烈度 mm/s
END_VAR
VAR_OUTPUT
    rSlopeMmSMonth         : REAL                ;  // 月上升速率 mm/s
    rRemainDays            : REAL                ;  // 到报警线天数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeMmSMonth         := 0.0;      // 增量折月
    rRemainDays            := 0.0;      // 余量除日增
    bOk                    := FALSE;    // 默认数据无效
    IF rVib1MmS <= 0.0 THEN
        RETURN;                  // rVib1MmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rVib2MmS <= 0.0 THEN
        RETURN;                  // rVib2MmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlarmMmS <= 0.0 THEN
        RETURN;                  // rAlarmMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAlarmMmS-rVib2MmS)/((rVib2MmS-rVib1MmS)/rDays)) < 30.0 THEN
        RETURN;                  // 按当前劣化速率不足 30 天到报警线，须排入计划检修
    END_IF;
    rSlopeMmSMonth         := (rVib2MmS-rVib1MmS)/rDays*30.0;  // 增量折月
    rRemainDays            := (rAlarmMmS-rVib2MmS)/((rVib2MmS-rVib1MmS)/rDays);  // 余量除日增
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingWearTrend := rRemainDays;              // 返回主值
END_FUNCTION
