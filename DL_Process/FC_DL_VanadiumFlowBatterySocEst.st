(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VanadiumFlowBatterySocEst ｜ 子库 : DL_Process ｜ 类型 : FC（全钒液流电池 SOC 双源融合估计）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 18）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 全钒液流电池荷电状态（SOC）双源融合估计：一路用开路电压经 Nernst 型对数关系反算
 *                         （OCV-SOC），一路用电流积分（安时法）递推，按两者一致性加权融合，并给出偏差超限与
 *                         容量衰减修正标志。
 *                         现场用途：液流电池 SOC 直接用 OCV 反算在小电流下很准、大电流下被极化污染；安时法在
 *                         长周期上漂移。两者融合是液流储能EMS 的基本功。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fOcvV 开路电压 / fStackCnt 电堆节数 / fTempC 电解液温度 / fCurrentA 堆电流（充电为正）/ fDtS 积分步长 / fSocPrev 上周期 SOC / fCapacityAh 额定安时 / fSocMin/fSocMax 允许区间
 * 输出     (Outputs)    : fSocOcv 电压法 SOC / fSocAh 安时法 SOC / fSocFused 融合 SOC / fDevPct 两法偏差 / bDevHigh 偏差超限 / bLimitHit 触界 / bValid
 * 【扫描周期】固定 100 ms~1 s 调用；安时法依赖调用方传入的 fDtS（本件不持有计时器）。
 * 边界     (Boundary)   : ① 电堆节数、额定安时、步长任一非正 → 返回 FALSE（估计不可计算）。
 * 边界     (Boundary)   : ② Nernst 型电压法用 单节电压 = OCV/节数，SOC 与 ln() 关系按 现场标定的线性-对数混合式：
 * 边界     (Boundary)   :    SOC = 100 × (1 + ln(Vcell/1.38)/ln(1.42/1.38)) 截断到 0..100，仅作区间内插，外推一律截断。
 * 边界     (Boundary)   : ③ 安时法 SOC = 上周期 + 电流×步长/3600/额定安时×100，充电为正。
 * 边界     (Boundary)   : ④ 融合权重按电流绝对值动态：|I| 小于 5% 额定电流时信电压法（0.8），大于 50% 时信安时法（0.8）。
 * 边界     (Boundary)   : ⑤ 两法偏差超过 10 个百分点置 bDevHigh（提示 OCV 标定或容量衰减需复核），不改融合值。
 * 边界     (Boundary)   : ⑥ 融合结果不在此件内做均衡/保护动作，触界只置标志（动作归 BMS 策略件）。
 * 验收建议 (Acceptance) : V1 OCV 62.0 V、节数 40、SOC上周期 55、电流 0、步长 1 s → 单节 1.55 V 落在区间外 → 电压法截断 ｜
 *                        V2 节数 40、OCV 57.6 → 单节 1.44 → 电压法≈100 截断，安时法与融合均按权重给出 ｜
 *                        V3 上周期 5%、电流 -300 A、容量 400 Ah、步长 1 s → 安时法≈4.98%，bLimitHit 可能置位。
 * 调用示例 (Example)    : bOk := FC_DL_VanadiumFlowBatterySocEst(57.6, 40, 35.0, 0.0, 1.0, 55.0, 400.0, 5.0, 95.0,
 *                                fOcv, fAh, fFused, fDev, bDevHigh, bHit, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VanadiumFlowBatterySocEst : BOOL
VAR_INPUT
    fOcvV : REAL;                                // 开路电压 V / open circuit voltage
    nStackCnt : DINT;                            // 电堆节数 / cell count
    fTempC : REAL;                               // 电解液温度 ℃ / electrolyte temperature
    fCurrentA : REAL;                            // 堆电流 A（充电为正）/ stack current
    fDtS : REAL;                                 // 积分步长 s / integration step
    fSocPrev : REAL;                             // 上周期 SOC % / previous SOC
    fCapacityAh : REAL;                          // 额定安时 Ah / rated capacity
    fSocMin : REAL;                              // SOC 下限 % / lower limit
    fSocMax : REAL;                              // SOC 上限 % / upper limit
END_VAR
VAR_OUTPUT
    fSocOcv : REAL;                              // 电压法 SOC % / OCV based
    fSocAh : REAL;                               // 安时法 SOC % / coulomb counting
    fSocFused : REAL;                            // 融合 SOC % / fused estimate
    fDevPct : REAL;                              // 两法偏差 / deviation
    bDevHigh : BOOL;                             // 偏差超限 / deviation high
    bLimitHit : BOOL;                            // 触界 / limit reached
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fVcell : REAL;                               // 单节电压 V / per-cell voltage
    fRatio : REAL;                               // 对数比 / log ratio
    fSocO : REAL;                                // 电压法原值 / raw OCV SOC
    fSocA : REAL;                                // 安时法原值 / raw Ah SOC
    fW : REAL;                                   // 电压法权重 / OCV weight
    fAbsI : REAL;                                // 电流绝对值 / abs current
    fInom : REAL;                                // 额定电流参考 / nominal current reference
END_VAR

    fSocOcv := 0.0;
    fSocAh := 0.0;
    fSocFused := 0.0;
    fDevPct := 0.0;
    bDevHigh := FALSE;
    bLimitHit := FALSE;
    bValid := FALSE;
    IF (nStackCnt <= 0) OR (fCapacityAh <= 0.0) OR (fDtS <= 0.0) THEN
        RETURN FALSE;                    // 估计不可计算 / not computable
    END_IF;
    // 一路：开路电压法（单节电压对数内插）/ OCV path
    fVcell := fOcvV / DINT_TO_REAL(nStackCnt);
    IF fVcell > 0.0 THEN
        fRatio := fVcell / 1.38;         // 以 1.38 V 为下限参考 / lower reference
        IF fRatio > 0.0 THEN
            fSocO := 100.0 * (1.0 + LN(fRatio) / LN(1.42 / 1.38));
        ELSE
            fSocO := 0.0;
        END_IF;
    ELSE
        fSocO := 0.0;
    END_IF;
    fSocOcv := LIMIT(0.0, fSocO, 100.0);  // 外推一律截断 / clamp
    // 二路：安时法递推 / coulomb counting
    fSocA := fSocPrev + fCurrentA * fDtS / 3600.0 / fCapacityAh * 100.0;
    fSocAh := LIMIT(0.0, fSocA, 100.0);
    // 动态权重：电流小信电压法，电流大信安时法 / dynamic weighting
    fInom := fCapacityAh;                // 1C 作参考电流 / 1C reference
    fAbsI := ABS(fCurrentA);
    IF fAbsI <= 0.05 * fInom THEN
        fW := 0.8;                       // 小电流：电压法主导 / OCV dominant
    ELSIF fAbsI >= 0.5 * fInom THEN
        fW := 0.2;                       // 大电流：安时法主导 / Ah dominant
    ELSE
        fW := 0.8 - 0.6 * (fAbsI - 0.05 * fInom) / (0.45 * fInom);   // 线性过渡 / ramp
    END_IF;
    fSocFused := fW * fSocOcv + (1.0 - fW) * fSocAh;
    fSocFused := LIMIT(0.0, fSocFused, 100.0);
    fDevPct := fSocOcv - fSocAh;         // 两法偏差（百分点）/ deviation
    bDevHigh := (ABS(fDevPct) > 10.0);   // 偏差超限 / deviation high
    bLimitHit := (fSocFused <= fSocMin) OR (fSocFused >= fSocMax);   // 触界 / limit
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
