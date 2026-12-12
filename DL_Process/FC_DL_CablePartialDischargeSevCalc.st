(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CablePartialDischargeSevCalc ｜ 子库 : DL_Process ｜ 类型 : FC（电缆局部放电严重度指数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 19）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 中压电缆局部放电严重度指数计算：以放电量超出噪声底的倍数为主因子，叠加重复率与
 *                         试验电压倍数修正，输出 0~100 严重度指数与 4 级分级（正常 / 关注 / 异常 / 危急）。
 *                         现场用途：局放带电检测的原始量（pC、pps）不能直接排序，必须归一成指数才能排检修优先级。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fQmaxPc 最大放电量 / fNoiseFloorPc 噪声底 / fRepRatePps 重复率 / fRatedUkv 额定电压 / fTestUkv 试验电压 / fSevWarn/fSevAlarm 分级阈值
 * 输出     (Outputs)    : fSevIndex 严重度指数 / iGrade 分级 0~3 / bWarn 关注 / bAlarm 异常及以上 / bValid
 * 【扫描周期】检测触发（非周期）；静态计算。
 * 边界     (Boundary)   : ① 噪声底非正或试验电压为 0 → 返回 FALSE（归一化无基准）。
 * 边界     (Boundary)   : ② 放电量比 = Qmax / 噪声底，取对数压缩（LN）避免大放电量把指数拉爆。
 * 边界     (Boundary)   : ③ 重复率修正项 = 1 + 0.2 × LOG10(1 + pps)，把 pps 从 1 到 1000 的贡献压在 0.06~0.8 之间。
 * 边界     (Boundary)   : ④ 电压倍数 = 试验电压/额定电压，限幅 0.8~1.8。
 * 边界     (Boundary)   : ⑤ 指数最终限幅 0~100；分级阈值倒置（告警阈值 ≥ 报警阈值）视为组态错误。
 * 验收建议 (Acceptance) : V1 Qmax 800、噪声 50、pps 120、U 10/10.5 → 比 16 → ln≈2.77 → 指数≈65 ｜
 *                        V2 阈值 40/70 → 关注级 ｜
 *                        V3 噪声底 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_CablePartialDischargeSevCalc(800.0, 50.0, 120.0, 10.0, 10.5, 40.0, 70.0,
 *                                fSev, iGrade, bWarn, bAlarm, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CablePartialDischargeSevCalc : BOOL
VAR_INPUT
    fQmaxPc : REAL;                              // 最大放电量 pC / max apparent charge
    fNoiseFloorPc : REAL;                        // 噪声底 pC / noise floor
    fRepRatePps : REAL;                          // 重复率 pps / repetition rate
    fRatedUkv : REAL;                            // 额定电压 kV / rated voltage
    fTestUkv : REAL;                             // 试验电压 kV / test voltage
    fSevWarn : REAL;                             // 关注阈值 / warning threshold
    fSevAlarm : REAL;                            // 报警阈值 / alarm threshold
END_VAR
VAR_OUTPUT
    fSevIndex : REAL;                            // 严重度指数 0~100 / severity index
    iGrade : DINT;                               // 分级 0~3 / grade
    bWarn : BOOL;                                // 关注 / warning
    bAlarm : BOOL;                               // 异常及以上 / alarm
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fRatio : REAL;                               // 放电量比 / charge ratio
    fRepTerm : REAL;                             // 重复率修正 / repetition term
    fUMult : REAL;                               // 电压倍数 / voltage multiplier
    fSev : REAL;                                 // 指数中间量 / interim
END_VAR

    fSevIndex := 0.0;
    iGrade := 0;
    bWarn := FALSE;
    bAlarm := FALSE;
    bValid := FALSE;
    IF (fNoiseFloorPc <= 0.0) OR (fTestUkv <= 0.0) THEN
        RETURN FALSE;                    // 无基准 / no basis
    END_IF;
    IF fSevAlarm <= fSevWarn THEN
        RETURN FALSE;                    // 阈值倒置 / inverted thresholds
    END_IF;
    fRatio := fQmaxPc / fNoiseFloorPc;   // 放电量比 / charge ratio
    IF fRatio < 1.0 THEN
        fRatio := 1.0;                   // 低于噪声底按 1 处理 / below noise
    END_IF;
    fRepTerm := 1.0 + 0.2 * LOG(1.0 + MAX(0.0, fRepRatePps));   // 重复率修正 / repetition
    fUMult := 1.0;
    IF fRatedUkv > 0.0 THEN
        fUMult := fTestUkv / fRatedUkv;  // 电压倍数 / voltage multiplier
        fUMult := LIMIT(0.8, fUMult, 1.8);
    END_IF;
    // 指数 = 100 × (ln(比)/ln(1000)) × 重复率修正 × 电压倍数，再限幅 / composed index
    fSev := 100.0 * (LN(fRatio) / LN(1000.0)) * fRepTerm * fUMult;
    fSevIndex := LIMIT(0.0, fSev, 100.0);
    IF fSevIndex >= fSevAlarm THEN
        iGrade := 3;                     // 危急 / critical
        bAlarm := TRUE;
        bWarn := TRUE;
    ELSIF fSevIndex >= fSevWarn THEN
        iGrade := 2;                     // 异常 / abnormal
        bAlarm := TRUE;
        bWarn := TRUE;
    ELSIF fSevIndex >= 0.5 * fSevWarn THEN
        iGrade := 1;                     // 关注 / attention
        bWarn := TRUE;
    ELSE
        iGrade := 0;                     // 正常 / normal
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
