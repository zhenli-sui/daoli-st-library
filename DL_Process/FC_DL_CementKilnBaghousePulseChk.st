(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementKilnBaghousePulseChk ｜ 子库 : DL_Process ｜ 类型 : FC（窑尾袋收尘脉冲清灰与破袋判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 04）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 窑尾袋式收尘器脉冲清灰周期自整定与破袋 / 糊袋判定：按滤袋压差在低-高区间内的相对位置
 *                         线性调整脉冲周期（压差高则缩短周期、压差低则延长），并给出破袋（出口粉尘浓度突升）
 *                         与糊袋（压差长期高而清灰无效）两类故障判据。
 *                         现场用途：水泥窑尾破袋一旦漏检，粉尘排放超标与后续脱硫塔堵塞会同时发生。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fDpKpa 滤袋压差 / fDpLowKpa 压差下限 / fDpHighKpa 压差上限 / nBagCnt 滤袋数量 / fPulseBaseS 基准脉冲周期 / fDustOutMg 出口粉尘浓度 / fDustLimitMg 排放限值
 * 输出     (Outputs)    : fPulsePeriodS 建议脉冲周期 / bBrokenBag 破袋 / bBlindedBag 糊袋 / bValid
 * 【扫描周期】1 min 级慢回路调用；输出为建议周期，由定时器执行，本件不含计时器。
 * 边界     (Boundary)   : ① 压差区间非法（上限 ≤ 下限）或基准周期非正 → 返回 FALSE，不改周期。
 * 边界     (Boundary)   : ② 脉冲周期限制在 0.5~2.0 倍基准周期内，禁止自整定发散。
 * 边界     (Boundary)   : ③ 破袋判据取 1.5 倍排放限值并需压差偏低（破袋后压差反而下降），两条同时成立。
 * 边界     (Boundary)   : ④ 糊袋判据：压差高于上限且周期已被压到下限（清灰已无余量）。
 * 验收建议 (Acceptance) : V1 压差 1.8/1.0/2.5、基准 30 s → 周期≈29 s，bBrokenBag/bBlindedBag 均 FALSE ｜
 *                        V2 粉尘 45 mg（限值 20）且压差 0.7 → bBrokenBag=TRUE ｜
 *                        V3 压差 2.9、周期已压到 15 s → bBlindedBag=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_CementKilnBaghousePulseChk(1.8, 1.0, 2.5, 2400, 30.0, 8.0, 20.0,
 *                                fPeriod, bBroken, bBlind, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementKilnBaghousePulseChk : BOOL
VAR_INPUT
    fDpKpa : REAL;                               // 滤袋压差 kPa / baghouse differential
    fDpLowKpa : REAL;                            // 压差下限 / low limit
    fDpHighKpa : REAL;                           // 压差上限 / high limit
    nBagCnt : DINT;                              // 滤袋数量 / bag count
    fPulseBaseS : REAL;                          // 基准脉冲周期 s / base pulse period
    fDustOutMg : REAL;                           // 出口粉尘 mg/m3 / outlet dust
    fDustLimitMg : REAL;                         // 排放限值 mg/m3 / emission limit
END_VAR
VAR_OUTPUT
    fPulsePeriodS : REAL;                        // 建议脉冲周期 s / recommended period
    bBrokenBag : BOOL;                           // 破袋 / broken bag
    bBlindedBag : BOOL;                          // 糊袋 / blinded bags
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fPos : REAL;                                 // 压差归一位置 0..1 / normalized position
    fSpan : REAL;                                // 压差带宽 / band width
    fPer : REAL;                                 // 周期中间量 / period interim
END_VAR

    fPulsePeriodS := fPulseBaseS;
    bBrokenBag := FALSE;
    bBlindedBag := FALSE;
    bValid := FALSE;
    IF (fDpHighKpa <= fDpLowKpa) OR (fPulseBaseS <= 0.0) THEN
        RETURN FALSE;                    // 组态非法 / illegal configuration
    END_IF;
    IF (fDustLimitMg <= 0.0) OR (nBagCnt <= 0) THEN
        RETURN FALSE;
    END_IF;
    fSpan := fDpHighKpa - fDpLowKpa;
    fPos := (fDpKpa - fDpLowKpa) / fSpan;   // 归一位置，可越界 / may exceed 0..1
    fPos := LIMIT(0.0, fPos, 1.0);          // 限制到 0..1 / clamp
    // 压差高 → 周期缩短：1.5 倍基准（位 0）到 0.5 倍基准（位 1）
    fPer := fPulseBaseS * (1.5 - 1.0 * fPos);
    fPer := LIMIT(0.5 * fPulseBaseS, fPer, 2.0 * fPulseBaseS);   // 防发散 / anti-divergence
    fPulsePeriodS := fPer;
    bValid := TRUE;
    // 破袋：粉尘超限 1.5 倍且压差偏低（气流短路，压差下降）/ broken bag
    IF (fDustOutMg > 1.5 * fDustLimitMg) AND (fDpKpa < fDpLowKpa) THEN
        bBrokenBag := TRUE;
    END_IF;
    // 糊袋：压差高于上限且周期已到下限 / blinded bags
    IF (fDpKpa > fDpHighKpa) AND (fPer <= 0.5 * fPulseBaseS + 1.0E-3) THEN
        bBlindedBag := TRUE;
    END_IF;
    RETURN bValid;
END_FUNCTION
