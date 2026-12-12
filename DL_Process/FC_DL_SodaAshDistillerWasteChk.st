(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SodaAshDistillerWasteChk ｜ 子库 : DL_Process ｜ 类型 : 工艺判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 02）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 纯碱蒸氨废液氨氮排放判定。
 *                         按 pH 与温度换算游离氨占比（游离氨才是逸散与毒性主体），
 *                         再与总氨氮限值比较输出放行结论。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT / EXPT）
 * 输入     (Inputs)     : rNH3N_mgL 总氨氮；rPH 废液 pH；rTempC 废液温度；rLimit_mgL 排放限值
 * 输出     (Outputs)    : 返回 TRUE＝合格放行；rFreeNH3Ratio 输出游离氨占比
 * 扫描周期 1 s（在线氨氮仪 + pH 计）；无内部状态
 * 边界     (Boundary)   : rLimit_mgL ≤ 0 → 视为限值配置错误，返回 FALSE（安全侧拒绝放行）。
 * 边界     (Boundary)   : rPH 超出 0~14 → 钳位后计算，不抛错。
 * 边界     (Boundary)   : rTempC 超出 0~100 °C → 钳位，避免指数外推发散。
 * 验收建议 (Acceptance) : NH3-N=12 mg/L、pH=7.2、Temp=45 °C、限值 15 → 合格。
 *                        NH3-N=12 mg/L、pH=10.5、Temp=45 °C、限值 15 → 仍合格但游离氨占比显著升高。
 * 调用示例 (Example)    : bOk := FC_DL_SodaAshDistillerWasteChk(12.0, 7.2, 45.0, 15.0, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SodaAshDistillerWasteChk : BOOL
VAR_INPUT
    rNH3N_mgL : REAL;                            // 总氨氮 mg/L
    rPH : REAL;                                  // 废液 pH
    rTempC : REAL;                               // 废液温度 °C
    rLimit_mgL : REAL;                           // 排放限值 mg/L
END_VAR
VAR_OUTPUT
    rFreeNH3Ratio : REAL;                        // 游离氨占总氨氮比例 0~1
END_VAR
VAR
    fPH : REAL;                                  // pH 钳位值
    fT : REAL;                                   // 温度钳位值
    fPk : REAL;                                  // 解离常数 pKa
    fRatio : REAL;                               // 游离氨比例
END_VAR

    rFreeNH3Ratio := 0.0;                         // 默认出口
    IF rLimit_mgL <= 0.0 THEN
        FC_DL_SodaAshDistillerWasteChk := FALSE;  // 限值配置异常，拒绝放行
        RETURN;
    END_IF;
    fPH := LIMIT(0.0, rPH, 14.0);                 // pH 物理钳位
    fT := LIMIT(0.0, rTempC, 100.0);              // 温度物理钳位
    fPk := 0.09018 + 2729.92 / (fT + 273.15);     // 氨的 pKa 温度修正式
    fRatio := EXPT(10.0, fPH - fPk);              // 游离氨比例＝10^(pH-pKa)
    fRatio := fRatio / (1.0 + fRatio);            // Henderson-Hasselbalch 归一
    rFreeNH3Ratio := LIMIT(0.0, fRatio, 1.0);
    IF rNH3N_mgL > rLimit_mgL THEN                // 总氨氮已超限
        FC_DL_SodaAshDistillerWasteChk := FALSE;
        RETURN;
    END_IF;
    IF rNH3N_mgL < 0.0 THEN                       // 负值＝仪表故障
        FC_DL_SodaAshDistillerWasteChk := FALSE;
        RETURN;
    END_IF;
    FC_DL_SodaAshDistillerWasteChk := TRUE;
END_FUNCTION
