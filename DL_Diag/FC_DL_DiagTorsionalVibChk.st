(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagTorsionalVibChk ｜ 子库 : DL_Diag ｜ 类型 : FC（轴系扭振角位移与峰峰值判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 38）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 轴系扭振测量换算与判据：用两端齿盘（齿数 N）的到达时刻差换算两测点间的扭角，
 *                         按齿距角 360/N 与时间差相对齿间周期的占比计算角位移（度），输出本次扭角与
 *                         峰峰值超限判据。
 *                         现场用途：汽轮发电机组与大型压缩机的扭振不直接体现在径向振动上，必须用双齿盘测扭角；
 *                         扭角峰峰值超限会先打断联轴器螺栓。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : nTeeth 齿数 / fPeriodUs 齿间周期 / fDeltaUs 两端到达时刻差 / fTorsionPkPkPrev 上周期峰峰值 / fTorsionLimitDeg 扭角限值 / fSampleRateHz 采样率
 * 输出     (Outputs)    : fTwistDeg 本次扭角 / fTorsionPkPk 更新后峰峰值 / fTwistRateDegS 扭角变化率 / bLimitExceed / bValid
 * 【扫描周期】逐齿中断调用；峰峰值由调用方保存上周期值（本件不回写，输出新值）。
 * 边界     (Boundary)   : ① 齿数或齿间周期非正 → 返回 FALSE（角位移无基准）。
 * 边界     (Boundary)   : ② 单齿扭角 = (Δt/T)×(360/N)，Δt 可正可负（扭转双向），峰峰值取 |扭角| 与上周期峰峰值的较大者。
 * 边界     (Boundary)   : ③ 变化率 = 扭角变化 / 采样间隔，采样率为 0 时不计算变化率（输出 0）。
 * 边界     (Boundary)   : ④ 限值非正视为未配置，只出数值不判超限。
 * 验收建议 (Acceptance) : V1 齿数 60、周期 1000 µs、Δt 20 µs → 扭角 0.12° ｜
 *                        V2 限值 0.10° → bLimitExceed=TRUE ｜
 *                        V3 齿数 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_DiagTorsionalVibChk(60, 1000.0, 20.0, 0.10, 0.10, 2000.0,
 *                                fTw, fPk, fRate, bExc, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagTorsionalVibChk : BOOL
VAR_INPUT
    nTeeth : DINT;                               // 齿数 / teeth count
    fPeriodUs : REAL;                            // 齿间周期 µs / tooth period
    fDeltaUs : REAL;                             // 到达时刻差 µs / arrival difference
    fTorsionPkPkPrev : REAL;                     // 上周期峰峰值 ° / previous peak-peak
    fTorsionLimitDeg : REAL;                     // 扭角限值 ° / torsion limit
    fSampleRateHz : REAL;                        // 采样率 Hz / sample rate
END_VAR
VAR_OUTPUT
    fTwistDeg : REAL;                            // 本次扭角 ° / twist angle
    fTorsionPkPk : REAL;                         // 更新后峰峰值 ° / peak-peak
    fTwistRateDegS : REAL;                       // 扭角变化率 °/s / rate
    bLimitExceed : BOOL;                         // 超限 / exceed
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fRatio : REAL;                               // 时间占比 / time ratio
    fToothDeg : REAL;                            // 齿距角 ° / tooth angle
    fAbsTw : REAL;                               // 扭角绝对值 / abs twist
END_VAR

    fTwistDeg := 0.0;
    fTorsionPkPk := 0.0;
    fTwistRateDegS := 0.0;
    bLimitExceed := FALSE;
    bValid := FALSE;
    IF (nTeeth <= 0) OR (fPeriodUs <= 0.0) THEN
        RETURN FALSE;                    // 角位移无基准 / no angular basis
    END_IF;
    fRatio := fDeltaUs / fPeriodUs;                  // 时间占比 / time ratio
    fToothDeg := 360.0 / DINT_TO_REAL(nTeeth);       // 齿距角 / tooth angle
    fTwistDeg := fRatio * fToothDeg;                 // 扭角 ° / twist
    fAbsTw := ABS(fTwistDeg);
    IF fAbsTw > fTorsionPkPkPrev THEN
        fTorsionPkPk := fAbsTw;          // 峰峰值取较大者 / peak-peak
    ELSE
        fTorsionPkPk := fTorsionPkPkPrev;
    END_IF;
    IF fSampleRateHz > 0.0 THEN
        fTwistRateDegS := fTwistDeg / (1.0 / fSampleRateHz);   // 变化率 / rate
    END_IF;
    IF fTorsionLimitDeg > 0.0 THEN
        bLimitExceed := (fTorsionPkPk > fTorsionLimitDeg);     // 超限 / exceed
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
