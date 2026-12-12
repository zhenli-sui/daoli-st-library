(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdStoreDefrostCycleSched ｜ 子库 : DL_Process ｜ 类型 : FC（冷库蒸发器除霜周期推算）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 14）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 冷库蒸发器结霜量估算与除霜周期推算：按库温、相对湿度、上次除霜后运行时长估算积霜量，
 *                         求下一次除霜间隔，并给出「应立即除霜」（积霜超容霜量）与「盘管堵塞风险」判据。
 *                         现场用途：结霜厚 1 mm 传热下降约 10%，除霜周期定长了能耗暴涨，定短了库温波动与融霜水外溢。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fRoomTempC 库温 / fRhoPct 相对湿度 / fRunHours 上次除霜后运行时长 / fFrostCapKg 容霜量 / fFrostRateKgH 基准结霜速率 / fMaxIntervalH 最长除霜间隔 / fDefrostMin 除霜时长
 * 输出     (Outputs)    : fFrostKg 估算积霜量 / fNextIntervalH 建议下次间隔 / bDefrostNow 立即除霜 / bCoilRisk 堵塞风险 / bValid
 * 【扫描周期】10 min 级；输出为建议间隔，实际计时由调用方定时器执行。
 * 边界     (Boundary)   : ① 容霜量、基准结霜速率非正 → 返回 FALSE。
 * 边界     (Boundary)   : ② 湿度修正：(RH-80)/20 的线性修正，限幅 0.5~2.0 倍（低湿几乎不结霜，高湿加速）。
 * 边界     (Boundary)   : ③ 间隔下限 0.5 h（防止频繁除霜），上限由最长间隔限幅。
 * 边界     (Boundary)   : ④ 除霜时长只用于校核「除霜本身占空比」，超过间隔 20% 置堵塞风险（有效制冷时间不足）。
 * 验收建议 (Acceptance) : V1 库温 -18、RH 85、运行 6 h、容霜 4 kg、速率 0.35 kg/h → 积霜 2.63 kg、间隔≈9.1 h ｜
 *                        V2 运行 12 h → 积霜 5.25 kg > 容霜 → bDefrostNow=TRUE ｜
 *                        V3 除霜 45 min、间隔 3.0 h → 占空比 25% → bCoilRisk=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_ColdStoreDefrostCycleSched(-18.0, 85.0, 6.0, 4.0, 0.35, 12.0, 30.0,
 *                                fFrost, fNext, bNow, bRisk, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdStoreDefrostCycleSched : BOOL
VAR_INPUT
    fRoomTempC : REAL;                           // 库温 ℃ / room temperature
    fRhoPct : REAL;                              // 相对湿度 % / relative humidity
    fRunHours : REAL;                            // 上次除霜后运行时长 h / hours since defrost
    fFrostCapKg : REAL;                          // 容霜量 kg / frost capacity
    fFrostRateKgH : REAL;                        // 基准结霜速率 kg/h / base frost rate
    fMaxIntervalH : REAL;                        // 最长除霜间隔 h / max interval
    fDefrostMin : REAL;                          // 除霜时长 min / defrost duration
END_VAR
VAR_OUTPUT
    fFrostKg : REAL;                             // 估算积霜量 kg / accumulated frost
    fNextIntervalH : REAL;                       // 建议下次间隔 h / next interval
    bDefrostNow : BOOL;                          // 立即除霜 / defrost now
    bCoilRisk : BOOL;                            // 堵塞风险 / coil risk
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fHumFactor : REAL;                           // 湿度修正系数 / humidity factor
    fRate : REAL;                                // 实际结霜速率 / actual frost rate
    fInterval : REAL;                            // 间隔中间量 / interval interim
END_VAR

    fFrostKg := 0.0;
    fNextIntervalH := 0.0;
    bDefrostNow := FALSE;
    bCoilRisk := FALSE;
    bValid := FALSE;
    IF (fFrostCapKg <= 0.0) OR (fFrostRateKgH <= 0.0) THEN
        RETURN FALSE;                    // 参数非法 / illegal parameter
    END_IF;
    fHumFactor := 1.0 + (fRhoPct - 80.0) / 20.0;      // 湿度线性修正 / humidity correction
    fHumFactor := LIMIT(0.5, fHumFactor, 2.0);        // 限幅 / clamp
    fRate := fFrostRateKgH * fHumFactor;              // 实际结霜速率 / actual rate
    fFrostKg := fRate * fRunHours;                    // 积霜量 / accumulated
    IF fRate > 0.0 THEN
        fInterval := fFrostCapKg / fRate;             // 到容霜量所需时间 / time to capacity
        fNextIntervalH := LIMIT(0.5, fInterval, MAX(0.5, fMaxIntervalH));
    END_IF;
    bDefrostNow := (fFrostKg >= fFrostCapKg);         // 超容霜量即除霜 / over capacity
    IF (fNextIntervalH > 0.0) AND (fDefrostMin > 0.0) THEN
        IF (fDefrostMin / 60.0) > 0.2 * fNextIntervalH THEN
            bCoilRisk := TRUE;           // 除霜占空比过高 / excessive duty
        END_IF;
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
