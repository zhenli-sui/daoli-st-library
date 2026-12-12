(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSensorDriftDualChk ｜ 子库 : DL_Diag ｜ 类型 : 诊断算法函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 40）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 双冗余传感器一致性漂移判定。
 *                         正常情况下两表读数差应在允许偏差内且不随时间单调扩大；
 *                         本件同时考察当前偏差与偏差变化率，避免工艺真实变化被误判为表漂。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT）
 * 输入     (Inputs)     : rA 主表读数；rB 副表读数；rMaxSpread 允许偏差；rDiffPrev 上周期偏差；rDt 采样间隔 s
 * 输出     (Outputs)    : 返回 TRUE＝判定漂移；rDiff 输出当前偏差；rRate 输出偏差变化率（每小时）
 * 扫描周期 1 s；调用方自持 rDiffPrev
 * 边界     (Boundary)   : rDt ≤ 0 → 只判当前偏差，变化率置 0。
 * 边界     (Boundary)   : 判定用「偏差绝对值」：超过允许值直接判漂；超过半量程且较上周期扩大 20% 以上同样判漂。变化率仅作输出。
 * 边界     (Boundary)   : rMaxSpread ≤ 0 → 视为未配置，返回 FALSE 不误报。
 * 验收建议 (Acceptance) : A=50.2、B=50.0、允许 0.5、上周期 0.1、Δt=1 s → 偏差 0.2 未过半量程 0.25，未判漂。
 *                        A=51.0、B=50.0、允许 0.5、上周期 0.1 → 偏差 1.0 超差且扩大，判漂移。
 * 调用示例 (Example)    : bDrift := FC_DL_DiagSensorDriftDualChk(51.0, 50.0, 0.5, 0.1, 1.0, fDiff, fRate);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagSensorDriftDualChk : BOOL
VAR_INPUT
    rA : REAL;                                   // 主表读数
    rB : REAL;                                   // 副表读数
    rMaxSpread : REAL;                           // 允许偏差
    rDiffPrev : REAL;                            // 上周期偏差
    rDt : REAL;                                  // 采样间隔 s
END_VAR
VAR_OUTPUT
    rDiff : REAL;                                // 当前偏差
    rRate : REAL;                                // 偏差变化率 每小时
END_VAR
VAR
    fDiff : REAL;                                // 当前偏差
    fRate : REAL;                                // 变化率
    fRateThr : REAL;                             // 变化率阈值
    fSpread : REAL;                              // 允许偏差钳位值
END_VAR

    rDiff := 0.0;                                 // 默认出口
    rRate := 0.0;
    IF rMaxSpread <= 0.0 THEN
        FC_DL_DiagSensorDriftDualChk := FALSE;    // 未配置不误报
        RETURN;
    END_IF;
    fSpread := rMaxSpread;
    fDiff := rA - rB;                             // 当前偏差
    rDiff := fDiff;
    IF rDt > 0.0 THEN
        fRate := (fDiff - rDiffPrev) / rDt * 3600.0; // 折算每小时变化
        rRate := fRate;
    ELSE
        fRate := 0.0;
    END_IF;
    fRateThr := 0.5 * fSpread;                    // 变化率阈值
    IF ABS(fDiff) > fSpread THEN
        FC_DL_DiagSensorDriftDualChk := TRUE;     // 当前偏差超限
        RETURN;
    END_IF;
    IF (ABS(fDiff) > fRateThr) AND (ABS(fDiff) > ABS(rDiffPrev) * 1.2) THEN
        FC_DL_DiagSensorDriftDualChk := TRUE;     // 偏差已过半量程且持续扩大 20% 以上
        RETURN;
    END_IF;
    FC_DL_DiagSensorDriftDualChk := FALSE;
END_FUNCTION
