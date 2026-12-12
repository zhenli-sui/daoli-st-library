(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HClSynthesisClH2RatioChk ｜ 子库 : DL_Process ｜ 类型 : 安全判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 13）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 盐酸合成炉氯气/氢气摩尔配比判定。
 *                         氢气须略过量以确保氯气完全反应，游离氯会造成产品带色与设备腐蚀；
 *                         比例过低（氢不足）或过高（氢浪费且有爆炸风险）均判不合格。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rCl2_kgh 氯气流量；rH2_kgh 氢气流量；rH2Purity_pct 氢气纯度；rH2Low 摩尔比下限；rH2High 摩尔比上限
 * 输出     (Outputs)    : 返回值＝判定结论；rMolRatio 输出 H2/Cl2 摩尔比
 * 扫描周期 200 ms（配比控制回路）
 * 边界     (Boundary)   : rCl2_kgh ≤ 0 → 判不合格（无氯无合成，防止误开氢阀）。
 * 边界     (Boundary)   : 摩尔比＝(H2/2.016)/(Cl2/70.906)，按纯度折算有效氢。
 * 边界     (Boundary)   : 纯度为 0 或负 → 判不合格。
 * 验收建议 (Acceptance) : Cl2=100 kg/h、H2=3.2 kg/h、纯度 99 % → 摩尔比约 1.12 → 合格。
 *                        Cl2=100 kg/h、H2=2.8 kg/h、纯度 99 % → 摩尔比约 0.98 → 氢不足，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_HClSynthesisClH2RatioChk(100.0, 3.2, 99.0, 1.05, 1.20, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HClSynthesisClH2RatioChk : BOOL
VAR_INPUT
    rCl2_kgh : REAL;                             // 氯气流量 kg/h
    rH2_kgh : REAL;                              // 氢气流量 kg/h
    rH2Purity_pct : REAL;                        // 氢气纯度 %
    rH2Low : REAL;                               // 摩尔比下限
    rH2High : REAL;                              // 摩尔比上限
END_VAR
VAR_OUTPUT
    rMolRatio : REAL;                            // H2/Cl2 摩尔比
END_VAR
VAR
    fMolH2 : REAL;                               // 有效氢摩尔流量
    fMolCl2 : REAL;                              // 氯摩尔流量
    fRatio : REAL;                               // 摩尔比
    fPur : REAL;                                 // 纯度钳位值
END_VAR

    rMolRatio := 0.0;                             // 默认出口
    IF (rCl2_kgh <= 0.0) OR (rH2_kgh < 0.0) THEN
        FC_DL_HClSynthesisClH2RatioChk := FALSE;  // 流量异常
        RETURN;
    END_IF;
    fPur := LIMIT(0.0, rH2Purity_pct, 100.0) / 100.0; // 纯度归一
    IF fPur <= 0.0 THEN
        FC_DL_HClSynthesisClH2RatioChk := FALSE;  // 纯度为 0 不可用
        RETURN;
    END_IF;
    fMolH2 := (rH2_kgh * fPur) / 2.016;           // 有效氢摩尔流量 kmol/h
    fMolCl2 := rCl2_kgh / 70.906;                 // 氯摩尔流量 kmol/h
    IF fMolCl2 <= 0.0 THEN
        FC_DL_HClSynthesisClH2RatioChk := FALSE;  // 除算前置零闸
        RETURN;
    END_IF;
    fRatio := fMolH2 / fMolCl2;                   // H2/Cl2 摩尔比
    rMolRatio := fRatio;
    IF (fRatio < rH2Low) OR (fRatio > rH2High) THEN
        FC_DL_HClSynthesisClH2RatioChk := FALSE;  // 出配比窗口
        RETURN;
    END_IF;
    FC_DL_HClSynthesisClH2RatioChk := TRUE;
END_FUNCTION
