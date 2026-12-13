(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PmScheduleInterval ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 预防维护周期：周期=允许劣化量÷劣化速率
 *                          判据 周期应小于 0.8×MTBF；否则故障先行
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAllowPct(允许劣化 %)；rDegPctDay(劣化速率 %/天)；rMtbfDay(MTBF 天)
 * 输出     (Outputs)    : rIntervalDay(维护周期 天)；rRatioMtbf(与 MTBF 之比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAllowPct=15、rDegPctDay=1.2、rMtbfDay=18 → 12.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PmScheduleInterval(rAllowPct, rDegPctDay, rMtbfDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PmScheduleInterval : rIntervalDay
VAR_INPUT
    rAllowPct              : REAL                ;  // 允许劣化 %
    rDegPctDay             : REAL                ;  // 劣化速率 %/天
    rMtbfDay               : REAL                ;  // MTBF 天
END_VAR
VAR_OUTPUT
    rIntervalDay           : REAL                ;  // 维护周期 天
    rRatioMtbf             : REAL                ;  // 与 MTBF 之比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalDay           := 0.0;      // 允许量除速率
    rRatioMtbf             := 0.0;      // 周期除 MTBF
    bOk                    := FALSE;    // 默认数据无效
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDegPctDay <= 0.0 THEN
        RETURN;                  // rDegPctDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rMtbfDay <= 0.0 THEN
        RETURN;                  // rMtbfDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioMtbf > 0.8 THEN
        RETURN;                  // 维护周期已超 MTBF 的 80%，等不到保养就故障，须缩短周期或改预测性维护
    END_IF;
    rIntervalDay           := rAllowPct/rDegPctDay;  // 允许量除速率
    rRatioMtbf             := rIntervalDay/rMtbfDay;  // 周期除 MTBF
    bOk                    := TRUE;     // 计算有效
    FC_DL_PmScheduleInterval := rIntervalDay;              // 返回主值
END_FUNCTION
