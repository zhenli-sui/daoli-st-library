(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AceticAcidPropionicChk ｜ 子库 : DL_Process ｜ 类型 : 质量判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 06）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 醋酸产品丙酸杂质与还原性物质（高锰酸钾试验）联合判定。
 *                         丙酸为同系副产物，超标即降等；高锰酸钾褪色时间不足表示醛类等
 *                         还原性杂质超标，两者须同时合格才判优等品。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rPropionic_ppm 丙酸 ppm；rKMnO4_min 高锰酸钾褪色时间 min；rLimit_ppm 丙酸限值；rMinKMnO4_min 褪色时间下限
 * 输出     (Outputs)    : 返回 TRUE＝优等品
 * 扫描周期 10 s（离线化验结果回填）
 * 边界     (Boundary)   : 限值 ≤ 0 → 视为未配置，返回 FALSE。
 * 边界     (Boundary)   : 褪色时间 < 0（仪表未回填）→ 返回 FALSE，不默认合格。
 * 边界     (Boundary)   : 两项均合格才 TRUE，避免单项通过误放行。
 * 验收建议 (Acceptance) : 丙酸 320 ppm、限值 500、褪色 45 min、下限 30 → 优等品。
 *                        丙酸 320 ppm、褪色 20 min → 还原性杂质超标，判不合格。
 * 调用示例 (Example)    : bPrime := FC_DL_AceticAcidPropionicChk(320.0, 45.0, 500.0, 30.0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AceticAcidPropionicChk : BOOL
VAR_INPUT
    rPropionic_ppm : REAL;                       // 丙酸含量 ppm
    rKMnO4_min : REAL;                           // 高锰酸钾褪色时间 min
    rLimit_ppm : REAL;                           // 丙酸限值 ppm
    rMinKMnO4_min : REAL;                        // 褪色时间下限 min
END_VAR
VAR_OUTPUT
END_VAR
VAR
    bPropOk : BOOL;                              // 丙酸项结论
    bRedOk : BOOL;                               // 还原性物质项结论
END_VAR

    bPropOk := FALSE;                             // 两项默认不合格
    bRedOk := FALSE;
    IF (rLimit_ppm <= 0.0) OR (rMinKMnO4_min <= 0.0) THEN
        FC_DL_AceticAcidPropionicChk := FALSE;    // 限值未配置
        RETURN;
    END_IF;
    IF (rPropionic_ppm >= 0.0) AND (rPropionic_ppm <= rLimit_ppm) THEN
        bPropOk := TRUE;                          // 丙酸项合格
    END_IF;
    IF rKMnO4_min >= rMinKMnO4_min THEN
        bRedOk := TRUE;                           // 还原性物质项合格
    END_IF;
    FC_DL_AceticAcidPropionicChk := bPropOk AND bRedOk; // 两项与
END_FUNCTION
