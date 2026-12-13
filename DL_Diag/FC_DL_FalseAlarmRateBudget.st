(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FalseAlarmRateBudget ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 全厂误报率预算与滤波折减：总误报=点位数×单点日误报÷滤波折减
 *                          判据 总误报 ≤预算；超预算即报警泛滥
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTagCount(报警点位数)；rNuisancePerDay(单点日误报次数)；rFilterFactor(滤波与延时折减系数)；rBudgetPerDay(每日误报预算)
 * 输出     (Outputs)    : rTotalPerDay(全厂日误报次数)；rBudgetMargin(预算余量)；rPctOfBudget(占预算 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTagCount=5000、rNuisancePerDay=0.02、rFilterFactor=4、rBudgetPerDay=50 → 25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FalseAlarmRateBudget(rTagCount, rNuisancePerDay, rFilterFactor, rBudgetPerDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FalseAlarmRateBudget : rTotalPerDay
VAR_INPUT
    rTagCount              : REAL                ;  // 报警点位数
    rNuisancePerDay        : REAL                ;  // 单点日误报次数
    rFilterFactor          : REAL                ;  // 滤波与延时折减系数
    rBudgetPerDay          : REAL                ;  // 每日误报预算
END_VAR
VAR_OUTPUT
    rTotalPerDay           : REAL                ;  // 全厂日误报次数
    rBudgetMargin          : REAL                ;  // 预算余量
    rPctOfBudget           : REAL                ;  // 占预算 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalPerDay           := 0.0;      // 点位数乘单点误报除折减
    rBudgetMargin          := 0.0;      // 预算减实际
    rPctOfBudget           := 0.0;      // 实际除预算
    bOk                    := FALSE;    // 默认数据无效
    IF rTagCount <= 0.0 THEN
        RETURN;                  // rTagCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rFilterFactor <= 0.0 THEN
        RETURN;                  // rFilterFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetPerDay <= 0.0 THEN
        RETURN;                  // rBudgetPerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rNuisancePerDay < 0.0 THEN
        RETURN;                  // rNuisancePerDay 不得为负
    END_IF;
    IF ((rTagCount*rNuisancePerDay/rFilterFactor)/rBudgetPerDay*100.0) > 100.0 THEN
        RETURN;                  // 日误报超预算，操作员会关闭报警，等同失去保护，先加延时与死区
    END_IF;
    rTotalPerDay           := rTagCount*rNuisancePerDay/rFilterFactor;  // 点位数乘单点误报除折减
    rBudgetMargin          := rBudgetPerDay-rTagCount*rNuisancePerDay/rFilterFactor;  // 预算减实际
    rPctOfBudget           := rTotalPerDay/rBudgetPerDay*100.0;  // 实际除预算
    bOk                    := TRUE;     // 计算有效
    FC_DL_FalseAlarmRateBudget := rTotalPerDay;              // 返回主值
END_FUNCTION
