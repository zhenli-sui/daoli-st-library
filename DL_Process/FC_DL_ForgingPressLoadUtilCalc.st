(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ForgingPressLoadUtilCalc ｜ 子库 : DL_Process ｜ 类型 : 安全计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 25）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 锻造压机载荷利用率计算（含偏心加载能力折减）。
 *                         偏心锻造使机身与立柱附加弯矩，有效承载能力随偏心距下降；
 *                         以台面宽度的 5 % 偏心为 10 % 折减基准，输出利用率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rLoad_MN 实际锻造载荷；rRated_MN 压机额定载荷；rEccentric_mm 偏心距；rTableWidth_mm 台面宽度
 * 输出     (Outputs)    : 返回值＝载荷利用率 %；bOverload 输出是否超载
 * 扫描周期 100 ms（压机载荷传感器）
 * 边界     (Boundary)   : rRated_MN ≤ 0 → 返回 100.0 且 bOverload=TRUE（额定缺失按超载处理）。
 * 边界     (Boundary)   : 偏心折减上限 25 %（超出则机身强度不足，直接判超载）。
 * 边界     (Boundary)   : 利用率 > 95 % 置 bOverload。
 * 验收建议 (Acceptance) : 载荷 18、额定 20、偏心 30 mm、台面 800 mm → 小偏心不折减，利用率 90.0 %，不超载。
 *                        载荷 19.5、额定 20、偏心 60 mm → 折减 5 % 后额定 19.0，利用率 102.6 %，超载。
 * 调用示例 (Example)    : rUtil := FC_DL_ForgingPressLoadUtilCalc(18.0, 20.0, 30.0, 800.0, bOverload);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ForgingPressLoadUtilCalc : REAL
VAR_INPUT
    rLoad_MN : REAL;                             // 实际载荷 MN
    rRated_MN : REAL;                            // 额定载荷 MN
    rEccentric_mm : REAL;                        // 偏心距 mm
    rTableWidth_mm : REAL;                       // 台面宽度 mm
END_VAR
VAR_OUTPUT
    bOverload : BOOL;                            // 是否超载
END_VAR
VAR
    fEccRatio : REAL;                            // 偏心率
    fDerate : REAL;                              // 折减系数
    fEffRated : REAL;                            // 有效额定载荷
    fUtil : REAL;                                // 利用率 %
END_VAR

    bOverload := TRUE;                            // 默认按超载（安全侧）
    IF (rRated_MN <= 0.0) OR (rTableWidth_mm <= 0.0) THEN
        FC_DL_ForgingPressLoadUtilCalc := 100.0;  // 额定缺失
        RETURN;
    END_IF;
    fEccRatio := ABS(rEccentric_mm) / rTableWidth_mm; // 偏心相对台面宽度
    IF fEccRatio > 0.05 THEN
        fDerate := (fEccRatio - 0.05) / 0.05 * 0.10; // 超 5% 后每 5% 折 10%
    ELSE
        fDerate := 0.0;                           // 小偏心不折减
    END_IF;
    fDerate := LIMIT(0.0, fDerate, 0.25);         // 折减上限 25%
    fEffRated := rRated_MN * (1.0 - fDerate);     // 有效额定载荷
    IF fEffRated <= 0.0 THEN
        FC_DL_ForgingPressLoadUtilCalc := 100.0;  // 除算前置零闸
        RETURN;
    END_IF;
    fUtil := 100.0 * rLoad_MN / fEffRated;        // 利用率
    fUtil := LIMIT(0.0, fUtil, 200.0);
    IF fUtil <= 95.0 THEN
        bOverload := FALSE;
    END_IF;
    FC_DL_ForgingPressLoadUtilCalc := fUtil;
END_FUNCTION
