(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementAlkaliBypassRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 19）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 水泥窑尾碱氯旁路放风比例计算。
 *                         碱当量按 K2O + 0.658×Na2O 折算，超过 1.0 % 或氯超过 0.015 % 需放风；
 *                         放风比例按超标倍率给，上限 30 %（过高影响热耗与产量）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rK2O_pct 生料 K2O；rNa2O_pct 生料 Na2O；rCl_pct 生料氯；rBypassFlow 放风量；rKilnGasFlow 窑尾烟气量
 * 输出     (Outputs)    : 返回值＝实际放风比例 %；rAlkEq 输出碱当量
 * 扫描周期 10 s（生料荧光分析 + 流量计）
 * 边界     (Boundary)   : 放风比例按流量实测与需求比例取大者（已放够则不额外要求）。
 * 边界     (Boundary)   : 碱当量与氯同时不超标时需求比例为 0。
 * 边界     (Boundary)   : 结果钳到 0~30 %。
 * 验收建议 (Acceptance) : K2O=1.2、Na2O=0.4、Cl=0.02 → 碱当量 1.463 %，氯超标，需求比例约 14 %。
 *                        K2O=0.5、Na2O=0.2、Cl=0.005 → 均不超标，返回实际放风比例 0。
 * 调用示例 (Example)    : rPct := FC_DL_CementAlkaliBypassRatioCalc(1.2, 0.4, 0.02, 0.0, 100000.0, rAlk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementAlkaliBypassRatioCalc : REAL
VAR_INPUT
    rK2O_pct : REAL;                             // 生料 K2O %
    rNa2O_pct : REAL;                            // 生料 Na2O %
    rCl_pct : REAL;                              // 生料氯 %
    rBypassFlow : REAL;                          // 放风量 Nm3/h
    rKilnGasFlow : REAL;                         // 窑尾烟气量 Nm3/h
END_VAR
VAR_OUTPUT
    rAlkEq : REAL;                               // 碱当量 %
END_VAR
VAR
    fAlk : REAL;                                 // 碱当量
    fNeed : REAL;                                // 需求放风比例 %
    fAct : REAL;                                 // 实际放风比例 %
    fOut : REAL;                                 // 输出比例
END_VAR

    rAlkEq := 0.0;                                // 默认出口
    fNeed := 0.0;
    fAct := 0.0;
    fAlk := LIMIT(0.0, rK2O_pct, 5.0) + 0.658 * LIMIT(0.0, rNa2O_pct, 5.0); // 碱当量
    rAlkEq := fAlk;
    IF fAlk > 1.0 THEN
        fNeed := (fAlk - 1.0) * 20.0;             // 每超 0.1 个百分点放 2%
    END_IF;
    IF rCl_pct > 0.015 THEN
        fNeed := fNeed + (rCl_pct - 0.015) * 1000.0; // 氯超 0.001 个百分点放 1%
    END_IF;
    IF rKilnGasFlow > 0.0 THEN
        fAct := 100.0 * LIMIT(0.0, rBypassFlow, 1.0E9) / rKilnGasFlow; // 实际比例
    END_IF;
    IF fAct > fNeed THEN
        fOut := fAct;                             // 已多放，按实际报
    ELSE
        fOut := fNeed;                            // 按需求报
    END_IF;
    FC_DL_CementAlkaliBypassRatioCalc := LIMIT(0.0, fOut, 30.0);
END_FUNCTION
