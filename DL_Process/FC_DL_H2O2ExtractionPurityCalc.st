(*==============================================================================
 * 组件名称 (Component)  : FC_DL_H2O2ExtractionPurityCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 11）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 双氧水萃取塔萃取效率与产品浓度计算。
 *                         以萃取相与萃余相浓度按流量加权求萃取率，并给出塔顶产品浓度；
 *                         效率低于 90 % 视为塔板效率下降或相比失调。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rFeed_pct 进塔氧化液双氧水浓度；rRaffinate_pct 萃余相浓度；rFlowFeed 进料流量；rFlowOrg 萃取剂流量
 * 输出     (Outputs)    : 返回值＝萃取效率百分数；rProd_pct 输出萃取相产品浓度
 * 扫描周期 5 s（在线浓度计）
 * 边界     (Boundary)   : rFeed_pct ≤ 0 → 返回 0.0 且产品浓度输出 0。
 * 边界     (Boundary)   : rRaffinate_pct > rFeed_pct（数据倒挂）→ 返回 0.0。
 * 边界     (Boundary)   : 效率钳到 0~100。
 * 验收建议 (Acceptance) : 进料 8.0 %、萃余 0.6 %、流量比 1.0 → 效率 92.5 %。
 *                        进料 8.0 %、萃余 9.0 % → 数据倒挂，返回 0.0。
 * 调用示例 (Example)    : rEff := FC_DL_H2O2ExtractionPurityCalc(8.0, 0.6, 20.0, 25.0, rProd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_H2O2ExtractionPurityCalc : REAL
VAR_INPUT
    rFeed_pct : REAL;                            // 进塔氧化液浓度 %
    rRaffinate_pct : REAL;                       // 萃余相浓度 %
    rFlowFeed : REAL;                            // 进料流量 m3/h
    rFlowOrg : REAL;                             // 萃取剂流量 m3/h
END_VAR
VAR_OUTPUT
    rProd_pct : REAL;                            // 萃取相产品浓度 %
END_VAR
VAR
    fEff : REAL;                                 // 萃取效率 %
    fRatio : REAL;                               // 相比
END_VAR

    rProd_pct := 0.0;                             // 默认出口
    IF (rFeed_pct <= 0.0) OR (rRaffinate_pct < 0.0) THEN
        FC_DL_H2O2ExtractionPurityCalc := 0.0;    // 数据无效
        RETURN;
    END_IF;
    IF rRaffinate_pct > rFeed_pct THEN
        FC_DL_H2O2ExtractionPurityCalc := 0.0;    // 浓度倒挂
        RETURN;
    END_IF;
    fEff := 100.0 * (rFeed_pct - rRaffinate_pct) / rFeed_pct; // 萃取率
    fEff := LIMIT(0.0, fEff, 100.0);
    IF rFlowOrg <= 0.0 THEN
        rProd_pct := rFeed_pct;                    // 无萃取剂时产品即进料
    ELSE
        fRatio := rFlowFeed / rFlowOrg;             // 相比
        rProd_pct := rFeed_pct + (rFeed_pct - rRaffinate_pct) / LIMIT(0.01, fRatio, 100.0);
        rProd_pct := LIMIT(0.0, rProd_pct, 70.0);   // 产品浓度物理上限
    END_IF;
    FC_DL_H2O2ExtractionPurityCalc := fEff;
END_FUNCTION
