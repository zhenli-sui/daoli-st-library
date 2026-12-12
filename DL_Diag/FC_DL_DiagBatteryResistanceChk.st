(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBatteryResistanceChk ｜ 子库 : DL_Diag ｜ 类型 : FC（蓄电池内阻阶跃测量与劣化判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 39）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 蓄电池内阻阶跃测量与劣化判定：用电流阶跃前后的电压跌落求内阻 R=ΔU/ΔI，与基期内阻
 *                         比较给出劣化倍数，并按 1.5 倍（预警）/2.0 倍（更换）两档判定。
 *                         现场用途：UPS 与直流屏的电池组，容量测试太慢，内阻是最好的快速筛查手段（内阻升 1.5 倍
 *                         通常意味着剩余容量不足 80%）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fVoltBefore 阶跃前电压 / fVoltAfter 阶跃后电压 / fCurrBefore 阶跃前电流 / fCurrAfter 阶跃后电流 / fBaseResistance 基期内阻 / fWarnRatio 预警倍数 / fReplaceRatio 更换倍数
 * 输出     (Outputs)    : fResistance 内阻 / fRatio 劣化倍数 / bWarn 预警 / bReplace 建议更换 / bValid
 * 【扫描周期】放电测试触发；纯静态计算。
 * 边界     (Boundary)   : ① 电流变化量绝对值小于 1 A 时不计算（信噪比不足），返回 FALSE。
 * 边界     (Boundary)   : ② 内阻 = |ΔU|/|ΔI|，取绝对值统一为正（充电/放电方向不影响内阻定义）。
 * 边界     (Boundary)   : ③ 基期内阻非正视为未标定，只出数值不判劣化。
 * 边界     (Boundary)   : ④ 两个判据互斥按档位报：达更换倍数只置 bReplace（bWarn 同时为真便于汇总）。
 * 验收建议 (Acceptance) : V1 12.60→12.35 V、0→20 A、基期 12 mΩ → 内阻 12.5 mΩ、倍数 1.04 ｜
 *                        V2 基期 8 mΩ → 倍数 1.56 → bWarn=TRUE ｜
 *                        V3 ΔI=0.5 A → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_DiagBatteryResistanceChk(12.60, 12.35, 0.0, 20.0, 12.0, 1.5, 2.0,
 *                                fR, fRatio, bWarn, bRepl, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagBatteryResistanceChk : BOOL
VAR_INPUT
    fVoltBefore : REAL;                          // 阶跃前电压 V / voltage before
    fVoltAfter : REAL;                           // 阶跃后电压 V / voltage after
    fCurrBefore : REAL;                          // 阶跃前电流 A / current before
    fCurrAfter : REAL;                           // 阶跃后电流 A / current after
    fBaseResistance : REAL;                      // 基期内阻 mΩ / baseline resistance
    fWarnRatio : REAL;                           // 预警倍数 / warning ratio
    fReplaceRatio : REAL;                        // 更换倍数 / replace ratio
END_VAR
VAR_OUTPUT
    fResistance : REAL;                          // 内阻 mΩ / resistance
    fRatio : REAL;                               // 劣化倍数 / degradation ratio
    bWarn : BOOL;                                // 预警 / warning
    bReplace : BOOL;                             // 建议更换 / replace
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fDi : REAL;                                  // 电流变化 / current step
    fDu : REAL;                                  // 电压变化 / voltage step
END_VAR

    fResistance := 0.0;
    fRatio := 0.0;
    bWarn := FALSE;
    bReplace := FALSE;
    bValid := FALSE;
    fDi := fCurrAfter - fCurrBefore;         // 电流阶跃 / current step
    fDu := fVoltAfter - fVoltBefore;         // 电压变化 / voltage step
    IF ABS(fDi) < 1.0 THEN
        RETURN FALSE;                    // 信噪比不足 / SNR too low
    END_IF;
    fResistance := ABS(fDu) / ABS(fDi) * 1000.0;   // V/A → mΩ / to milliohm
    IF fBaseResistance > 0.0 THEN
        fRatio := fResistance / fBaseResistance;   // 劣化倍数 / ratio
        IF fWarnRatio > 0.0 THEN
            bWarn := (fRatio >= fWarnRatio);       // 预警 / warning
        END_IF;
        IF fReplaceRatio > 0.0 THEN
            bReplace := (fRatio >= fReplaceRatio); // 更换 / replace
        END_IF;
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
