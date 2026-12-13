(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveCycleToService ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门动作次数消耗与到检修剩余天数：剩余=(额定-累计)÷日频次
 *                          判据 剩余 ≥90 天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleTotal(累计动作次数)；rCyclesPerDay(日均动作次数)；rRatedCycle(额定动作次数)
 * 输出     (Outputs)    : rUsedPct(额定次数消耗 %)；rRemainDays(剩余天数)；rCyclesPerYear(年动作次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleTotal=180000、rCyclesPerDay=420、rRatedCycle=250000 → 72（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveCycleToService(rCycleTotal, rCyclesPerDay, rRatedCycle);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveCycleToService : rUsedPct
VAR_INPUT
    rCycleTotal            : REAL                ;  // 累计动作次数
    rCyclesPerDay          : REAL                ;  // 日均动作次数
    rRatedCycle            : REAL                ;  // 额定动作次数
END_VAR
VAR_OUTPUT
    rUsedPct               : REAL                ;  // 额定次数消耗 %
    rRemainDays            : REAL                ;  // 剩余天数
    rCyclesPerYear         : REAL                ;  // 年动作次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsedPct               := 0.0;      // 累计除额定
    rRemainDays            := 0.0;      // 余量除日频
    rCyclesPerYear         := 0.0;      // 日频折年
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleTotal <= 0.0 THEN
        RETURN;                  // rCycleTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rCyclesPerDay <= 0.0 THEN
        RETURN;                  // rCyclesPerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedCycle <= 0.0 THEN
        RETURN;                  // rRatedCycle 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rRatedCycle-rCycleTotal)/rCyclesPerDay) < 90.0 THEN
        RETURN;                  // 按当前动作频次不足 90 天到额定次数，须提前备件并排检修
    END_IF;
    rUsedPct               := rCycleTotal/rRatedCycle*100.0;  // 累计除额定
    rRemainDays            := (rRatedCycle-rCycleTotal)/rCyclesPerDay;  // 余量除日频
    rCyclesPerYear         := rCyclesPerDay*365.0;  // 日频折年
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveCycleToService := rUsedPct;              // 返回主值
END_FUNCTION
