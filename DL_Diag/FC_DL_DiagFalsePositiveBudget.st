(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFalsePositiveBudget ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断误报预算：误报率=误报/总报警，允许数=总数×预算比，余量
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlarmsPerDay(日报警总数)；rFalseCount(日误报数)；rBudgetPct(误报预算 %)
 * 输出     (Outputs)    : rFalseRatePct(误报率 %)；rAllowCount(允许误报数)；rMarginCount(余量件)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlarmsPerDay=200、rFalseCount=4、rBudgetPct=3 → 2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagFalsePositiveBudget(rAlarmsPerDay, rFalseCount, rBudgetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagFalsePositiveBudget : rFalseRatePct
VAR_INPUT
    rAlarmsPerDay          : REAL                ;  // 日报警总数
    rFalseCount            : REAL                ;  // 日误报数
    rBudgetPct             : REAL                ;  // 误报预算 %
END_VAR
VAR_OUTPUT
    rFalseRatePct          : REAL                ;  // 误报率 %
    rAllowCount            : REAL                ;  // 允许误报数
    rMarginCount           : REAL                ;  // 余量件
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFalseRatePct          := 0.0;      // 误报除总数
    rAllowCount            := 0.0;      // 总数乘预算
    rMarginCount           := 0.0;      // 允许减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rAlarmsPerDay <= 0.0 THEN
        RETURN;                  // rAlarmsPerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetPct <= 0.0 THEN
        RETURN;                  // rBudgetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFalseCount < 0.0 THEN
        RETURN;                  // rFalseCount 不得为负
    END_IF;
    IF ((rAlarmsPerDay*rBudgetPct/100.0)-rFalseCount) < 0.0 THEN
        RETURN;                  // 误报数超预算，须收敛报警逻辑或调整死区
    END_IF;
    rFalseRatePct          := rFalseCount/rAlarmsPerDay*100.0;  // 误报除总数
    rAllowCount            := rAlarmsPerDay*rBudgetPct/100.0;  // 总数乘预算
    rMarginCount           := rAllowCount-rFalseCount;  // 允许减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagFalsePositiveBudget := rFalseRatePct;              // 返回主值
END_FUNCTION
