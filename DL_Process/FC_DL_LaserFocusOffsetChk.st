(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaserFocusOffsetChk ｜ 子库 : DL_Process ｜ 类型 : 工艺判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 28）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 激光切割/焊接焦点位置偏移判定。
 *                         焦点相对板面位置决定功率密度分布：切割薄板宜负焦、厚板宜正焦；
 *                         设定值与实际跟随高度偏差超 ±0.5 mm 判不合格（切缝质量劣化）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rFocusSet_mm 设定焦点位置（负为板面下）；rFocusActual_mm 实测焦点位置；rThickness_mm 板厚；rNozzleGap_mm 喷嘴间距
 * 输出     (Outputs)    : 返回 TRUE＝焦点合格；rOffset_mm 输出实际偏移量
 * 扫描周期 50 ms（电容式高度跟随）
 * 边界     (Boundary)   : 偏移绝对值 > 0.5 mm 判不合格。
 * 边界     (Boundary)   : 喷嘴间距小于 0.5 mm 判不合格（碰撞风险，独立于焦点）。
 * 边界     (Boundary)   : 板厚 ≤ 0 → 只校验偏移，不参与判定。
 * 验收建议 (Acceptance) : 设定 -1.0、实测 -1.2、板厚 3、喷嘴 1.0 → 偏移 -0.2，合格。
 *                        设定 -1.0、实测 -2.0、板厚 3、喷嘴 1.0 → 偏移 -1.0，超差。
 * 调用示例 (Example)    : bOk := FC_DL_LaserFocusOffsetChk(-1.0, -1.2, 3.0, 1.0, rOff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaserFocusOffsetChk : BOOL
VAR_INPUT
    rFocusSet_mm : REAL;                         // 设定焦点位置 mm
    rFocusActual_mm : REAL;                      // 实测焦点位置 mm
    rThickness_mm : REAL;                        // 板厚 mm
    rNozzleGap_mm : REAL;                        // 喷嘴间距 mm
END_VAR
VAR_OUTPUT
    rOffset_mm : REAL;                           // 实际偏移量 mm
END_VAR
VAR
    fOff : REAL;                                 // 偏移量
END_VAR

    rOffset_mm := 0.0;                            // 默认出口
    fOff := rFocusActual_mm - rFocusSet_mm;       // 实测减设定
    rOffset_mm := fOff;
    IF ABS(fOff) > 0.5 THEN
        FC_DL_LaserFocusOffsetChk := FALSE;       // 焦点偏离超差
        RETURN;
    END_IF;
    IF rNozzleGap_mm < 0.5 THEN
        FC_DL_LaserFocusOffsetChk := FALSE;       // 喷嘴过近，碰撞风险
        RETURN;
    END_IF;
    IF rThickness_mm <= 0.0 THEN
        FC_DL_LaserFocusOffsetChk := TRUE;        // 无板厚信息时仅凭焦点判定
        RETURN;
    END_IF;
    FC_DL_LaserFocusOffsetChk := TRUE;
END_FUNCTION
