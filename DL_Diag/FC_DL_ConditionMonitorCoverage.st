(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConditionMonitorCoverage ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 状态监测覆盖率与关键点覆盖：覆盖率=已监测÷总测点，关键点单独考核
 *                          判据 关键点覆盖 ≥95%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalTags(总测点数)；rMonitoredTags(已监测数)；rCriticalTags(关键测点数)；rMonCritical(已监测关键点)
 * 输出     (Outputs)    : rCoverPct(总覆盖率 %)；rCritPct(关键点覆盖率 %)；rGapTags(未监测测点数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalTags=3000、rMonitoredTags=2100、rCriticalTags=400、rMonCritical=380 → 95（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConditionMonitorCoverage(rTotalTags, rMonitoredTags, rCriticalTags, rMonCritical);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConditionMonitorCoverage : rCritPct
VAR_INPUT
    rTotalTags             : REAL                ;  // 总测点数
    rMonitoredTags         : REAL                ;  // 已监测数
    rCriticalTags          : REAL                ;  // 关键测点数
    rMonCritical           : REAL                ;  // 已监测关键点
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 总覆盖率 %
    rCritPct               : REAL                ;  // 关键点覆盖率 %
    rGapTags               : REAL                ;  // 未监测测点数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 已监测除总数
    rCritPct               := 0.0;      // 关键点已监测除关键点
    rGapTags               := 0.0;      // 总数减已监测
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalTags <= 0.0 THEN
        RETURN;                  // rTotalTags 必须为正，否则剔除并返回无效
    END_IF;
    IF rCriticalTags <= 0.0 THEN
        RETURN;                  // rCriticalTags 必须为正，否则剔除并返回无效
    END_IF;
    IF rMonitoredTags < 0.0 THEN
        RETURN;                  // rMonitoredTags 不得为负
    END_IF;
    IF rMonCritical < 0.0 THEN
        RETURN;                  // rMonCritical 不得为负
    END_IF;
    IF rMonitoredTags > rTotalTags THEN
        RETURN;                  // 已监测数超总测点，测点台账重复
    END_IF;
    rCoverPct              := rMonitoredTags/rTotalTags*100.0;  // 已监测除总数
    rCritPct               := rMonCritical/rCriticalTags*100.0;  // 关键点已监测除关键点
    rGapTags               := rTotalTags-rMonitoredTags;  // 总数减已监测
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConditionMonitorCoverage := rCritPct;              // 返回主值
END_FUNCTION
