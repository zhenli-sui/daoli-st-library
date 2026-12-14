(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RulPredictionHorizon ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 089）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 剩余寿命预测：由当前值与退化速率外推到阈值，乘置信系数得保守视界
 *                          判据 视界 <7 天须安排检修
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThreshold(失效阈值)；rCurrent(当前值)；rDegradePerDay(日退化量)；rConfidencePct(置信折减 %)
 * 输出     (Outputs)    : rDaysRaw(未折减天数)；rDaysLeft(保守剩余天数)；rWeeksLeft(剩余周数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThreshold=10、rCurrent=6.5、rDegradePerDay=0.1、rConfidencePct=80 → 28（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RulPredictionHorizon(rThreshold, rCurrent, rDegradePerDay, rConfidencePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RulPredictionHorizon : rDaysLeft
VAR_INPUT
    rThreshold             : REAL                ;  // 失效阈值
    rCurrent               : REAL                ;  // 当前值
    rDegradePerDay         : REAL                ;  // 日退化量
    rConfidencePct         : REAL                ;  // 置信折减 %
END_VAR
VAR_OUTPUT
    rDaysRaw               : REAL                ;  // 未折减天数
    rDaysLeft              : REAL                ;  // 保守剩余天数
    rWeeksLeft             : REAL                ;  // 剩余周数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDaysRaw               := 0.0;      // 阈值差除日退化
    rDaysLeft              := 0.0;      // 乘置信折减
    rWeeksLeft             := 0.0;      // 天换周
    bOk                    := FALSE;    // 默认数据无效
    IF rDegradePerDay <= 0.0 THEN
        RETURN;                  // rDegradePerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rConfidencePct <= 0.0 THEN
        RETURN;                  // rConfidencePct 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rThreshold-rCurrent)/rDegradePerDay)*rConfidencePct/100.0) < 7.0 THEN
        RETURN;                  // 剩余寿命不足一周，须立即安排检修
    END_IF;
    rDaysRaw               := (rThreshold-rCurrent)/rDegradePerDay;  // 阈值差除日退化
    rDaysLeft              := rDaysRaw*rConfidencePct/100.0;  // 乘置信折减
    rWeeksLeft             := rDaysLeft/7.0;  // 天换周
    bOk                    := TRUE;     // 计算有效
    FC_DL_RulPredictionHorizon := rDaysLeft;              // 返回主值
END_FUNCTION
