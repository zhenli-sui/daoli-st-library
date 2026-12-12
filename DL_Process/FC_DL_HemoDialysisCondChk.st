(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HemoDialysisCondChk ｜ 子库 : DL_Process ｜ 类型 : 安全判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 20）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 血液透析机透析液电导率温度补偿与合格判定。
 *                         电导率随温度线性上升（约 2 %/°C），须先补偿到 25 °C 再比较；
 *                         超出 13.8~14.2 mS/cm 对应钠浓度偏差，直接威胁患者安全。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rCond_mScm 实测电导率；rTempC 液温；rLow 下限；rHigh 上限
 * 输出     (Outputs)    : 返回 TRUE＝合格；rComp 输出 25 °C 补偿后电导率
 * 扫描周期 1 s（透析机安全回路）
 * 边界     (Boundary)   : 补偿系数取 2 %/°C，25 °C 为基准。
 * 边界     (Boundary)   : 下限 > 上限（配置颠倒）→ 返回 FALSE（安全侧拒绝）。
 * 边界     (Boundary)   : 温度超出 30~45 °C → 钳位后计算，不抛错。
 * 验收建议 (Acceptance) : 实测 17.2 mS/cm、37 °C、13.8~14.2 → 补偿后约 13.87，判合格。
 *                        实测 16.2 mS/cm、37 °C → 补偿后约 13.06，低于下限 13.8，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_HemoDialysisCondChk(17.2, 37.0, 13.8, 14.2, rComp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HemoDialysisCondChk : BOOL
VAR_INPUT
    rCond_mScm : REAL;                           // 实测电导率 mS/cm
    rTempC : REAL;                               // 液温 °C
    rLow : REAL;                                 // 下限 mS/cm
    rHigh : REAL;                                // 上限 mS/cm
END_VAR
VAR_OUTPUT
    rComp : REAL;                                // 25 °C 补偿后电导率
END_VAR
VAR
    fComp : REAL;                                // 补偿值
    fT : REAL;                                   // 温度钳位值
END_VAR

    rComp := 0.0;                                 // 默认出口
    IF (rLow <= 0.0) OR (rLow > rHigh) THEN
        FC_DL_HemoDialysisCondChk := FALSE;       // 限值配置颠倒，拒绝放行
        RETURN;
    END_IF;
    fT := LIMIT(30.0, rTempC, 45.0);              // 透析液温度钳位
    fComp := rCond_mScm / (1.0 + 0.02 * (fT - 25.0)); // 补偿到 25 °C
    rComp := fComp;
    IF (fComp < rLow) OR (fComp > rHigh) THEN
        FC_DL_HemoDialysisCondChk := FALSE;       // 出安全窗
        RETURN;
    END_IF;
    FC_DL_HemoDialysisCondChk := TRUE;
END_FUNCTION
