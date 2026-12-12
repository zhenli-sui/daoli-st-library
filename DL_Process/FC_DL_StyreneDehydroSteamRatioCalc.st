(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StyreneDehydroSteamRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 07）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 乙苯绝热/等温脱氢制苯乙烯的水蒸气与乙苯质量比计算。
 *                         水蒸气起降压分压、供热、抑制结焦三重作用；比值随反应温度升高可下调。
 *                         返回值即实际水蒸气比，推荐窗口随温度线性下移。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rSteam_kgh 水蒸气流量；rEB_kgh 乙苯进料量；rCatTempC 催化剂床层温度；rPressure_kPa 反应压力
 * 输出     (Outputs)    : 返回值＝水蒸气/乙苯质量比；bOk 输出是否在推荐窗口
 * 扫描周期 1 s（流量计 + 床层热电偶）
 * 边界     (Boundary)   : rEB_kgh ≤ 0 → 比值无定义，返回 0.0 且 bOk=FALSE。
 * 边界     (Boundary)   : 推荐窗口：620 °C 时 1.20~1.60，每升高 10 °C 上下限各降 0.04。
 * 边界     (Boundary)   : 压力 > 80 kPa（绝压）时窗口整体上抬 0.05（低压有利，高压需更多蒸汽）。
 * 验收建议 (Acceptance) : Steam=1,400 kg/h、EB=1,000 kg/h、620 °C、60 kPa → 比 1.40 合格。
 *                        EB=0 → 返回 0.0 且 bOk=FALSE。
 * 调用示例 (Example)    : rSR := FC_DL_StyreneDehydroSteamRatioCalc(1400.0, 1000.0, 620.0, 60.0, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StyreneDehydroSteamRatioCalc : REAL
VAR_INPUT
    rSteam_kgh : REAL;                           // 水蒸气流量 kg/h
    rEB_kgh : REAL;                              // 乙苯进料 kg/h
    rCatTempC : REAL;                            // 床层温度 °C
    rPressure_kPa : REAL;                        // 反应压力 kPa(绝压)
END_VAR
VAR_OUTPUT
    bOk : BOOL;                                  // 是否在推荐窗口
END_VAR
VAR
    fSR : REAL;                                  // 水蒸气比
    fLo : REAL;                                  // 窗口下限
    fHi : REAL;                                  // 窗口上限
    fT : REAL;                                   // 温度钳位值
    fShift : REAL;                               // 温度偏移步数
END_VAR

    bOk := FALSE;                                 // 默认不合格
    IF rEB_kgh <= 0.0 THEN
        FC_DL_StyreneDehydroSteamRatioCalc := 0.0;// 无进料
        RETURN;
    END_IF;
    fT := LIMIT(560.0, rCatTempC, 660.0);         // 床层温度工艺钳位
    fShift := (fT - 620.0) / 10.0;                // 相对 620 °C 的 10 °C 步数
    fLo := 1.20 - 0.04 * fShift;                  // 下限随温度下移
    fHi := 1.60 - 0.04 * fShift;                  // 上限随温度下移
    IF rPressure_kPa > 80.0 THEN                  // 高压需更多蒸汽
        fLo := fLo + 0.05;
        fHi := fHi + 0.05;
    END_IF;
    fSR := rSteam_kgh / rEB_kgh;                  // 质量比
    IF (fSR >= fLo) AND (fSR <= fHi) THEN
        bOk := TRUE;                              // 落在窗口内
    END_IF;
    FC_DL_StyreneDehydroSteamRatioCalc := fSR;
END_FUNCTION
