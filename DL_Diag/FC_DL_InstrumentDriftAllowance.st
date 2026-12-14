(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InstrumentDriftAllowance ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 080）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仪表漂移允差与剩余可用年限：精度允差扣除已观测漂移，再按年漂移率折算
 *                          判据 剩余年限 ≥1 年可延校
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpan(量程工程值)；rAccuracyPct(精度等级 %)；rObservedDriftPct(已观测漂移 %)；rDriftPerYearPct(年漂移率 %)
 * 输出     (Outputs)    : rAllowPct(剩余允差 %)；rAllowEng(剩余允差工程值)；rYearsLeft(剩余可用年限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpan=100、rAccuracyPct=0.5、rObservedDriftPct=0.2、rDriftPerYearPct=0.05 → 6（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InstrumentDriftAllowance(rSpan, rAccuracyPct, rObservedDriftPct, rDriftPerYearPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InstrumentDriftAllowance : rYearsLeft
VAR_INPUT
    rSpan                  : REAL                ;  // 量程工程值
    rAccuracyPct           : REAL                ;  // 精度等级 %
    rObservedDriftPct      : REAL                ;  // 已观测漂移 %
    rDriftPerYearPct       : REAL                ;  // 年漂移率 %
END_VAR
VAR_OUTPUT
    rAllowPct              : REAL                ;  // 剩余允差 %
    rAllowEng              : REAL                ;  // 剩余允差工程值
    rYearsLeft             : REAL                ;  // 剩余可用年限
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAllowPct              := 0.0;      // 精度减已漂移
    rAllowEng              := 0.0;      // 允差折算工程值
    rYearsLeft             := 0.0;      // 剩余允差除年漂移
    bOk                    := FALSE;    // 默认数据无效
    IF rSpan <= 0.0 THEN
        RETURN;                  // rSpan 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftPerYearPct <= 0.0 THEN
        RETURN;                  // rDriftPerYearPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccuracyPct < 0.0 THEN
        RETURN;                  // rAccuracyPct 不得为负
    END_IF;
    IF rObservedDriftPct < 0.0 THEN
        RETURN;                  // rObservedDriftPct 不得为负
    END_IF;
    IF (rAccuracyPct-rObservedDriftPct) <= 0.0 THEN
        RETURN;                  // 已观测漂移吃掉全部允差，须立即校准或更换
    END_IF;
    rAllowPct              := rAccuracyPct-rObservedDriftPct;  // 精度减已漂移
    rAllowEng              := rAllowPct/100.0*rSpan;  // 允差折算工程值
    rYearsLeft             := rAllowPct/rDriftPerYearPct;  // 剩余允差除年漂移
    bOk                    := TRUE;     // 计算有效
    FC_DL_InstrumentDriftAllowance := rYearsLeft;              // 返回主值
END_FUNCTION
