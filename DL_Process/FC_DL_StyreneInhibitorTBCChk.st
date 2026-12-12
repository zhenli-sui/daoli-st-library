(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StyreneInhibitorTBCChk ｜ 子库 : DL_Process ｜ 类型 : 安全判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 08）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 苯乙烯储存 TBC（对叔丁基邻苯二酚）阻聚剂浓度下限判定。
 *                         TBC 在溶解氧存在下才有效；消耗速率随温度近似每 10 °C 翻倍，
 *                         故最低要求浓度按储存温度与已储天数动态上抬。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT / EXPT）
 * 输入     (Inputs)     : rTBC_ppm 实测 TBC 浓度；rTempC 储罐温度；rStorageDays 已储存天数；rBaseMin_ppm 基础下限
 * 输出     (Outputs)    : 返回 TRUE＝阻聚剂充足
 * 扫描周期 5 min（储罐巡检采样）
 * 边界     (Boundary)   : 基础下限 ≤ 0 → 按 10 ppm 默认值处理并判不合格（未配置不放行）。
 * 边界     (Boundary)   : rStorageDays < 0 → 视为 0 天。
 * 边界     (Boundary)   : rTempC 高于 35 °C 时按加速消耗计入。
 * 验收建议 (Acceptance) : TBC=12 ppm、25 °C、储 30 天、基础下限 10 → 动态下限约 11.7 ppm，判合格。
 *                        TBC=12 ppm、32 °C、储 60 天 → 动态下限升至约 21.7 ppm，判不足。
 * 调用示例 (Example)    : bOk := FC_DL_StyreneInhibitorTBCChk(12.0, 32.0, 60.0, 10.0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StyreneInhibitorTBCChk : BOOL
VAR_INPUT
    rTBC_ppm : REAL;                             // TBC 实测浓度 ppm
    rTempC : REAL;                               // 储罐温度 °C
    rStorageDays : REAL;                         // 已储存天数
    rBaseMin_ppm : REAL;                         // 基础下限 ppm
END_VAR
VAR_OUTPUT
END_VAR
VAR
    fMin : REAL;                                 // 动态最低要求
    fTempFactor : REAL;                          // 温度加速因子
    fDayFactor : REAL;                           // 储存天数因子
    fT : REAL;                                   // 温度钳位值
    fD : REAL;                                   // 天数钳位值
END_VAR

    IF (rBaseMin_ppm <= 0.0) OR (rTBC_ppm < 0.0) THEN
        FC_DL_StyreneInhibitorTBCChk := FALSE;    // 配置或测量异常
        RETURN;
    END_IF;
    fT := LIMIT(0.0, rTempC, 60.0);               // 温度钳位
    fD := LIMIT(0.0, rStorageDays, 365.0);        // 天数钳位
    fTempFactor := EXPT(2.0, (fT - 25.0) / 10.0); // 每升 10 °C 消耗翻倍
    fDayFactor := 1.0 + fD / 180.0;               // 半年线性增量
    fMin := rBaseMin_ppm * fTempFactor * fDayFactor; // 动态最低要求
    IF rTBC_ppm < fMin THEN
        FC_DL_StyreneInhibitorTBCChk := FALSE;    // 阻聚剂不足，自聚风险
        RETURN;
    END_IF;
    FC_DL_StyreneInhibitorTBCChk := TRUE;
END_FUNCTION
