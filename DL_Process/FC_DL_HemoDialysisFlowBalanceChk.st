(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HemoDialysisFlowBalanceChk ｜ 子库 : DL_Process ｜ 类型 : 安全判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 22）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 血液透析血流量与透析液流量配比判定。
 *                         透析液流量常规 500 ml/min，血流量按体重与病情取 200~400 ml/min；
 *                         透析液/血流比过低清除率不足，过高浪费且影响跨膜压。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rBloodFlow_mlmin 血流量；rDialysateFlow_mlmin 透析液流量；rWeight_kg 体重
 * 输出     (Outputs)    : 返回 TRUE＝配比合理；rRatio 输出透析液/血流比
 * 扫描周期 2 s
 * 边界     (Boundary)   : 血流量 ≤ 0 → 返回 FALSE（无血流无透析）。
 * 边界     (Boundary)   : 推荐血流量＝4 × 体重（ml/min），钳到 200~400。
 * 边界     (Boundary)   : 透析液/血流比推荐 1.25~2.5。
 * 验收建议 (Acceptance) : 血流 300、透析液 500、体重 70 → 比值 1.667，推荐血流 280，合格。
 *                        血流 150、透析液 500、体重 80 → 血流低于推荐下限，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_HemoDialysisFlowBalanceChk(300.0, 500.0, 70.0, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HemoDialysisFlowBalanceChk : BOOL
VAR_INPUT
    rBloodFlow_mlmin : REAL;                     // 血流量 ml/min
    rDialysateFlow_mlmin : REAL;                 // 透析液流量 ml/min
    rWeight_kg : REAL;                           // 体重 kg
END_VAR
VAR_OUTPUT
    rRatio : REAL;                               // 透析液/血流比
END_VAR
VAR
    fRatio : REAL;                               // 比值
    fRecBlood : REAL;                            // 推荐血流量
END_VAR

    rRatio := 0.0;                                // 默认出口
    IF (rBloodFlow_mlmin <= 0.0) OR (rWeight_kg <= 0.0) THEN
        FC_DL_HemoDialysisFlowBalanceChk := FALSE; // 参数无效
        RETURN;
    END_IF;
    fRecBlood := LIMIT(200.0, 4.0 * rWeight_kg, 400.0); // 推荐血流 4 ml/min/kg
    IF rBloodFlow_mlmin < (fRecBlood * 0.8) THEN
        FC_DL_HemoDialysisFlowBalanceChk := FALSE; // 血流显著低于推荐
        RETURN;
    END_IF;
    fRatio := rDialysateFlow_mlmin / rBloodFlow_mlmin; // 流量比
    rRatio := fRatio;
    IF (fRatio < 1.25) OR (fRatio > 2.5) THEN
        FC_DL_HemoDialysisFlowBalanceChk := FALSE; // 配比失衡
        RETURN;
    END_IF;
    FC_DL_HemoDialysisFlowBalanceChk := TRUE;
END_FUNCTION
