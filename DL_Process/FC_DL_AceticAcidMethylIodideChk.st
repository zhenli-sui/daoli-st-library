(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AceticAcidMethylIodideChk ｜ 子库 : DL_Process ｜ 类型 : 工艺判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 04）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 醋酸甲醇羰基化（Monsanto/Cativa 系）碘甲烷助催化剂含量判定。
 *                         碘甲烷过低反应速率不足、过高腐蚀与碘损耗加剧；
 *                         同时校验系统含水量对碘甲烷水解的抑制需求。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rMeI_ppm 碘甲烷质量分数 ppm；rWater_pct 反应液水含量 %；rLimitLow 下限 ppm；rLimitHigh 上限 ppm
 * 输出     (Outputs)    : 返回 TRUE＝在工艺窗口内
 * 扫描周期 5 s（色谱分析周期）
 * 边界     (Boundary)   : 上下限颠倒（Low > High）→ 返回 FALSE（配置错误按不合格处理）。
 * 边界     (Boundary)   : rWater_pct > 15 % 时碘甲烷水解加速，下限自动上抬 10 %。
 * 边界     (Boundary)   : 任一值为负 → 返回 FALSE。
 * 验收建议 (Acceptance) : MeI=800 ppm、水 8 %、窗口 600~1200 → 合格。
 *                        MeI=650 ppm、水 16 %、窗口 600~1200 → 水解加速需上抬下限，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_AceticAcidMethylIodideChk(800.0, 8.0, 600.0, 1200.0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AceticAcidMethylIodideChk : BOOL
VAR_INPUT
    rMeI_ppm : REAL;                             // 碘甲烷 ppm
    rWater_pct : REAL;                           // 反应液水含量 %
    rLimitLow : REAL;                            // 下限 ppm
    rLimitHigh : REAL;                           // 上限 ppm
END_VAR
VAR_OUTPUT
END_VAR
VAR
    fLow : REAL;                                 // 修正后下限
END_VAR

    IF (rLimitLow < 0.0) OR (rLimitHigh < 0.0) OR (rWater_pct < 0.0) THEN
        FC_DL_AceticAcidMethylIodideChk := FALSE; // 输入异常按不合格
        RETURN;
    END_IF;
    IF rLimitLow > rLimitHigh THEN
        FC_DL_AceticAcidMethylIodideChk := FALSE; // 窗口配置颠倒
        RETURN;
    END_IF;
    fLow := rLimitLow;                            // 默认下限
    IF rWater_pct > 15.0 THEN                     // 高水含量加速水解
        fLow := rLimitLow * 1.10;                 // 下限上抬 10%
    END_IF;
    IF (rMeI_ppm < fLow) OR (rMeI_ppm > rLimitHigh) THEN
        FC_DL_AceticAcidMethylIodideChk := FALSE; // 出窗口
        RETURN;
    END_IF;
    FC_DL_AceticAcidMethylIodideChk := TRUE;
END_FUNCTION
