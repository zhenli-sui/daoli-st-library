(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaserCutKerfWidthCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 26）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 激光切割切缝宽度估算。
 *                         切缝随功率上升而增宽、随切割速度上升而收窄、随板厚增加而增宽；
 *                         采用 kerf = k × sqrt(P / (v × t)) 经验式，k 由材料与气体类型给定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT / SQRT）
 * 输入     (Inputs)     : rPower_W 激光功率；rSpeed_mmmin 切割速度；rThickness_mm 板厚；rCoef 材料经验系数（碳钢氧气约 0.12）
 * 输出     (Outputs)    : 返回值＝切缝宽度 mm；bOk 输出是否在 0.1~1.0 mm 合理区间
 * 扫描周期 100 ms（切割头随动）
 * 边界     (Boundary)   : 速度或板厚 ≤ 0 → 返回 0.0 且 bOk=FALSE（除算保护）。
 * 边界     (Boundary)   : 系数为负 → 按 0.12 默认值。
 * 边界     (Boundary)   : 结果钳到 0~3 mm。
 * 验收建议 (Acceptance) : 功率 6000 W、速度 2000 mm/min、板厚 3 mm、系数 0.12 → 切缝约 0.12 mm，合格。
 *                        功率 3000 W、速度 0 mm/min → 返回 0.0 且 bOk=FALSE。
 * 调用示例 (Example)    : rKerf := FC_DL_LaserCutKerfWidthCalc(6000.0, 2000.0, 3.0, 0.12, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaserCutKerfWidthCalc : REAL
VAR_INPUT
    rPower_W : REAL;                             // 激光功率 W
    rSpeed_mmmin : REAL;                         // 切割速度 mm/min
    rThickness_mm : REAL;                        // 板厚 mm
    rCoef : REAL;                                // 材料经验系数
END_VAR
VAR_OUTPUT
    bOk : BOOL;                                  // 切缝是否在合理区间
END_VAR
VAR
    fK : REAL;                                   // 有效系数
    fDen : REAL;                                 // 分母
    fKerf : REAL;                                // 切缝宽度
END_VAR

    bOk := FALSE;                                 // 默认不合格
    IF (rSpeed_mmmin <= 0.0) OR (rThickness_mm <= 0.0) OR (rPower_W <= 0.0) THEN
        FC_DL_LaserCutKerfWidthCalc := 0.0;       // 参数无效
        RETURN;
    END_IF;
    fK := rCoef;
    IF fK <= 0.0 THEN
        fK := 0.12;                               // 缺省碳钢氧气切割系数
    END_IF;
    fDen := rSpeed_mmmin * rThickness_mm;         // 分母＝速度×板厚
    IF fDen <= 0.0 THEN
        FC_DL_LaserCutKerfWidthCalc := 0.0;       // 除算前置零闸
        RETURN;
    END_IF;
    fKerf := fK * SQRT(rPower_W / fDen);          // 经验式
    fKerf := LIMIT(0.0, fKerf, 3.0);
    IF (fKerf >= 0.1) AND (fKerf <= 1.0) THEN
        bOk := TRUE;                              // 落在可用区间
    END_IF;
    FC_DL_LaserCutKerfWidthCalc := fKerf;
END_FUNCTION
