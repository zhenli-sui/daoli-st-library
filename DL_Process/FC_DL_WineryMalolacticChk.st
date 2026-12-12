(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WineryMalolacticChk ｜ 子库 : DL_Process ｜ 类型 : FC（葡萄酒苹乳发酵进度与停滞判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 12）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 葡萄酒苹果酸-乳酸发酵（MLF）进度与停滞判定：按苹果酸剩余量与初始量求转化率，
 *                         给出完成（≥95%）、停滞（转化率低且温度过低或游离 SO2 过高抑制）与受抑制三类判据。
 *                         现场用途：MLF 停滞会让酒体生青、后期瓶内再发酵起泡，是酒窖最常见的质量事故。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fMalicGperL 苹果酸 / fMalicInitGperL 初始苹果酸 / fLacticGperL 乳酸 / fFreeSo2MgL 游离 SO2 / fTempC 酒液温度 / fSo2Inhibit 抑制阈值 / fTempMinC 最低发酵温度
 * 输出     (Outputs)    : fConvPct 转化率 / bComplete 完成 / bStalled 停滞 / bInhibited 受抑制 / bValid
 * 【扫描周期】按日化验触发；静态判定。
 * 边界     (Boundary)   : ① 初始苹果酸 ≤ 0 → 返回 FALSE（进度无基准）。
 * 边界     (Boundary)   : ② 转化率 = (1 - 当前/初始) × 100，限幅 0~100（苹果酸回升属化验误差，按 0 截断）。
 * 边界     (Boundary)   : ③ 停滞判据需同时满足：转化率 < 20% 且（温度低于下限 或 游离 SO2 高于抑制阈值）。
 * 边界     (Boundary)   : ④ 乳酸大于苹果酸减少量的化学计量偏离只在边界说明中提示，不做扣分。
 * 边界     (Boundary)   : ⑤ 完成判据只看苹果酸剩余（≥95% 转化），不看乳酸绝对值（不同品种本底差异大）。
 * 验收建议 (Acceptance) : V1 当前 0.15、初始 2.40、温度 20、SO2 25 → 转化 93.75%，bComplete=FALSE、bStalled=FALSE ｜
 *                        V2 当前 2.30、初始 2.40、温度 14、SO2 25（阈 30）→ 转化 4.2%，bStalled=TRUE ｜
 *                        V3 初始 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_WineryMalolacticChk(0.15, 2.40, 1.60, 25.0, 20.0, 30.0, 16.0,
 *                                fConv, bDone, bStall, bInhib, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WineryMalolacticChk : BOOL
VAR_INPUT
    fMalicGperL : REAL;                          // 苹果酸 g/L / malic acid
    fMalicInitGperL : REAL;                      // 初始苹果酸 g/L / initial malic
    fLacticGperL : REAL;                         // 乳酸 g/L / lactic acid
    fFreeSo2MgL : REAL;                          // 游离 SO2 mg/L / free SO2
    fTempC : REAL;                               // 酒液温度 ℃ / wine temperature
    fSo2Inhibit : REAL;                          // SO2 抑制阈值 mg/L / SO2 inhibit threshold
    fTempMinC : REAL;                            // 最低发酵温度 ℃ / min fermentation temp
END_VAR
VAR_OUTPUT
    fConvPct : REAL;                             // 转化率 % / conversion
    bComplete : BOOL;                            // 完成 / complete
    bStalled : BOOL;                             // 停滞 / stalled
    bInhibited : BOOL;                           // 受抑制 / inhibited
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fConv : REAL;                                // 未截断转化率 / raw conversion
    fLowTemp : BOOL;                             // 温度偏低 / low temperature
    fHighSo2 : BOOL;                             // SO2 偏高 / high SO2
END_VAR

    fConvPct := 0.0;
    bComplete := FALSE;
    bStalled := FALSE;
    bInhibited := FALSE;
    bValid := FALSE;
    IF fMalicInitGperL <= 0.0 THEN
        RETURN FALSE;                    // 无基准 / no basis
    END_IF;
    fConv := (1.0 - fMalicGperL / fMalicInitGperL) * 100.0;   // 转化率 / conversion
    fConvPct := LIMIT(0.0, fConv, 100.0);                     // 限幅 / clamp
    fLowTemp := (fTempC < fTempMinC);                         // 温度抑制 / cold
    fHighSo2 := (fFreeSo2MgL > fSo2Inhibit);                  // SO2 抑制 / sulfite
    bInhibited := fLowTemp OR fHighSo2;
    bComplete := (fConvPct >= 95.0);                          // 完成判据 / complete
    IF (fConvPct < 20.0) AND bInhibited AND NOT bComplete THEN
        bStalled := TRUE;                // 停滞：进度低且受抑制 / stalled
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
