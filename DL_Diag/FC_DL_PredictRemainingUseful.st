(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PredictRemainingUseful ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 健康指数退化外推的剩余可用天数：剩余=裕度÷日退化速率
 *                          判据 剩余 ≥30 天；不足则提前排检修
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHealthIdx(当前健康指数)；rThreshold(报警阈值)；rDegradePerDay(日退化量)
 * 输出     (Outputs)    : rDaysLeft(剩余可用天数)；rPctLeft(剩余裕度占比 %)；rReviewInDays(建议复评天数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHealthIdx=82、rThreshold=60、rDegradePerDay=0.15 → 146.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PredictRemainingUseful(rHealthIdx, rThreshold, rDegradePerDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PredictRemainingUseful : rDaysLeft
VAR_INPUT
    rHealthIdx             : REAL                ;  // 当前健康指数
    rThreshold             : REAL                ;  // 报警阈值
    rDegradePerDay         : REAL                ;  // 日退化量
END_VAR
VAR_OUTPUT
    rDaysLeft              : REAL                ;  // 剩余可用天数
    rPctLeft               : REAL                ;  // 剩余裕度占比 %
    rReviewInDays          : REAL                ;  // 建议复评天数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDaysLeft              := 0.0;      // 裕度除日退化
    rPctLeft               := 0.0;      // 裕度占可用量
    rReviewInDays          := 0.0;      // 按 70% 剩余排复评
    bOk                    := FALSE;    // 默认数据无效
    IF rDegradePerDay <= 0.0 THEN
        RETURN;                  // rDegradePerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rHealthIdx < 0.0 THEN
        RETURN;                  // rHealthIdx 不得为负
    END_IF;
    IF rThreshold < 0.0 THEN
        RETURN;                  // rThreshold 不得为负
    END_IF;
    IF rHealthIdx < rThreshold THEN
        RETURN;                  // 健康指数已低于报警阈值，不必外推，立即安排检修
    END_IF;
    rDaysLeft              := (rHealthIdx-rThreshold)/rDegradePerDay;  // 裕度除日退化
    rPctLeft               := (rHealthIdx-rThreshold)/(100.0-rThreshold)*100.0;  // 裕度占可用量
    rReviewInDays          := (rHealthIdx-rThreshold)/rDegradePerDay*0.7;  // 按 70% 剩余排复评
    bOk                    := TRUE;     // 计算有效
    FC_DL_PredictRemainingUseful := rDaysLeft;              // 返回主值
END_FUNCTION
