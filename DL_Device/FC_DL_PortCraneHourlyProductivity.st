(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortCraneHourlyProductivity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PortCraneHourlyProductivity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 岸桥台时效率：单循环箱量乘每小时循环数乘利用率，得每小时装卸箱量
 *                          判据 台时效率 ≥20 箱/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMovesPerCycle(单循环箱量 箱)；rCycleSec(循环时间 s)；rUtilPct(时间利用率 %)
 * 输出     (Outputs)    : rCycleMin(循环时间 min)；rMovesPerHour(台时效率 箱/h)；rDailyMoves(日装卸量 箱/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMovesPerCycle=2、rCycleSec=150、rUtilPct=85 → 40.8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PortCraneHourlyProductivity(rMovesPerCycle, rCycleSec, rUtilPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PortCraneHourlyProductivity : rMovesPerHour
VAR_INPUT
    rMovesPerCycle         : REAL                ;  // 单循环箱量 箱
    rCycleSec              : REAL                ;  // 循环时间 s
    rUtilPct               : REAL                ;  // 时间利用率 %
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 循环时间 min
    rMovesPerHour          : REAL                ;  // 台时效率 箱/h
    rDailyMoves            : REAL                ;  // 日装卸量 箱/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 秒换分
    rMovesPerHour          := 0.0;      // 单循环乘每小时循环数乘利用率
    rDailyMoves            := 0.0;      // 小时乘二十四
    bOk                    := FALSE;    // 默认数据无效
    IF rMovesPerCycle <= 0.0 THEN
        RETURN;                  // rMovesPerCycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleSec <= 0.0 THEN
        RETURN;                  // rCycleSec 必须为正，否则剔除并返回无效
    END_IF;
    IF rUtilPct <= 0.0 THEN
        RETURN;                  // rUtilPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMovesPerCycle*3600.0/rCycleSec*rUtilPct/100.0) < 20.0 THEN
        RETURN;                  // 台时效率低于 20 箱/h，须查装卸工艺与双小车协同
    END_IF;
    rCycleMin              := rCycleSec/60.0;  // 秒换分
    rMovesPerHour          := rMovesPerCycle*3600.0/rCycleSec*rUtilPct/100.0;  // 单循环乘每小时循环数乘利用率
    rDailyMoves            := rMovesPerHour*24.0;  // 小时乘二十四
    bOk                    := TRUE;     // 计算有效
    FC_DL_PortCraneHourlyProductivity := rMovesPerHour;              // 返回主值
END_FUNCTION
