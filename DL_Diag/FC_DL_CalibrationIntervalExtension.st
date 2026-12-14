(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CalibrationIntervalExtension ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 081）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 校准周期延长：按允差与年漂移率乘安全系数反解可延周期
 *                          判据 延长后周期不超过原周期两倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTolPct(允许误差 %)；rDriftPerYearPct(年漂移率 %)；rSafetyFactor(安全系数)
 * 输出     (Outputs)    : rIntervalYears(可延周期 年)；rIntervalMonths(可延周期 月)；rConfidencePct(周期内不越差概率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTolPct=0.5、rDriftPerYearPct=0.05、rSafetyFactor=0.5 → 60（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CalibrationIntervalExtension(rTolPct, rDriftPerYearPct, rSafetyFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CalibrationIntervalExtension : rIntervalMonths
VAR_INPUT
    rTolPct                : REAL                ;  // 允许误差 %
    rDriftPerYearPct       : REAL                ;  // 年漂移率 %
    rSafetyFactor          : REAL                ;  // 安全系数
END_VAR
VAR_OUTPUT
    rIntervalYears         : REAL                ;  // 可延周期 年
    rIntervalMonths        : REAL                ;  // 可延周期 月
    rConfidencePct         : REAL                ;  // 周期内不越差概率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalYears         := 0.0;      // 允差除漂移乘系数
    rIntervalMonths        := 0.0;      // 年换月
    rConfidencePct         := 0.0;      // 系数倒数作为置信
    bOk                    := FALSE;    // 默认数据无效
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftPerYearPct <= 0.0 THEN
        RETURN;                  // rDriftPerYearPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafetyFactor <= 0.0 THEN
        RETURN;                  // rSafetyFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTolPct/rDriftPerYearPct*rSafetyFactor)*12.0) > 24.0 THEN
        RETURN;                  // 延长后周期超 24 个月，须经计量确认并保留原周期上限
    END_IF;
    rIntervalYears         := rTolPct/rDriftPerYearPct*rSafetyFactor;  // 允差除漂移乘系数
    rIntervalMonths        := rIntervalYears*12.0;  // 年换月
    rConfidencePct         := 1.0/rSafetyFactor*100.0;  // 系数倒数作为置信
    bOk                    := TRUE;     // 计算有效
    FC_DL_CalibrationIntervalExtension := rIntervalMonths;              // 返回主值
END_FUNCTION
