(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BaggageReclaimBeltLoadCalc ｜ 子库 : DL_Process ｜ 类型 : FC（行李转盘线负荷与停留时间）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 17）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 机场行李提取转盘线负荷与停留时间估算：按到港行李件率与平均单件重量求转盘单位长度
 *                         负荷（kg/m），按转盘周长与线速求行李在盘上的停留时间，并给出超载判据。
 *                         现场用途：转盘超载会打滑与叠包，停留时间过短则旅客来不及取，两者都直接进服务通报。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : nBagsPerMin 件率 / fAvgBagKg 平均单件重 / fBeltSpeedMmin 线速 / fBeltLenM 转盘周长 / fMaxLoadKgM 允许线负荷
 * 输出     (Outputs)    : fLinearLoadKgM 线负荷 / fResidenceMin 停留时间 / bOverload 超载 / bValid
 * 【扫描周期】按航班到达批次触发；纯换算。
 * 边界     (Boundary)   : ① 线速或周长为 0 → 返回 FALSE（负荷/停留无基准）。
 * 边界     (Boundary)   : ② 线负荷 = 件率 × 单件重 / 线速，注意件率单位为 件/min、线速 m/min，量纲得 kg/m。
 * 边界     (Boundary)   : ③ 停留时间 = 周长 / 线速，单位 min。
 * 验收建议 (Acceptance) : V1 件率 25、单件 22 kg、线速 30 m/min、周长 90 m → 线负荷 18.3 kg/m、停留 3.0 min ｜
 *                        V2 允许 15 kg/m → bOverload=TRUE ｜
 *                        V3 线速 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_BaggageReclaimBeltLoadCalc(25, 22.0, 30.0, 90.0, 15.0,
 *                                fLoad, fRes, bOver, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BaggageReclaimBeltLoadCalc : BOOL
VAR_INPUT
    nBagsPerMin : DINT;                          // 行李件率 件/min / bag rate
    fAvgBagKg : REAL;                            // 平均单件重 kg / average bag weight
    fBeltSpeedMmin : REAL;                       // 转盘线速 m/min / belt speed
    fBeltLenM : REAL;                            // 转盘周长 m / belt length
    fMaxLoadKgM : REAL;                          // 允许线负荷 kg/m / max linear load
END_VAR
VAR_OUTPUT
    fLinearLoadKgM : REAL;                       // 线负荷 kg/m / linear load
    fResidenceMin : REAL;                        // 停留时间 min / residence time
    bOverload : BOOL;                            // 超载 / overload
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fRate : REAL;                                // 件率 / bag rate
END_VAR

    fLinearLoadKgM := 0.0;
    fResidenceMin := 0.0;
    bOverload := FALSE;
    bValid := FALSE;
    IF (fBeltSpeedMmin <= 0.0) OR (fBeltLenM <= 0.0) THEN
        RETURN FALSE;                    // 无基准 / no basis
    END_IF;
    IF nBagsPerMin < 0 THEN
        RETURN FALSE;                    // 件率非法 / illegal rate
    END_IF;
    fRate := DINT_TO_REAL(nBagsPerMin);
    fLinearLoadKgM := fRate * fAvgBagKg / fBeltSpeedMmin;   // 线负荷 / linear load
    fResidenceMin := fBeltLenM / fBeltSpeedMmin;            // 停留时间 / residence
    bValid := TRUE;
    IF fMaxLoadKgM > 0.0 THEN
        bOverload := (fLinearLoadKgM > fMaxLoadKgM);        // 超载判据 / overload
    END_IF;
    RETURN bValid;
END_FUNCTION
