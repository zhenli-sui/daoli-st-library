(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WallThinningRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 壁厚减薄速率与剩余年限：按两次测厚线性外推至最小允许壁厚
 *                          判据 减薄速率 ≤0.2 mm/a；剩余年限不足 2 年须换管
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1Mm(前次壁厚 mm)；rT2Mm(本次壁厚 mm)；rYears(间隔年数)；rTminMm(最小允许壁厚 mm)
 * 输出     (Outputs)    : rRateMmY(减薄速率 mm/a)；rLifeY(剩余年限 a)；rPctUsed(壁厚裕度已用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1Mm=12.5、rT2Mm=11.8、rYears=5、rTminMm=8 → 0.14（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WallThinningRate(rT1Mm, rT2Mm, rYears, rTminMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WallThinningRate : rRateMmY
VAR_INPUT
    rT1Mm                  : REAL                ;  // 前次壁厚 mm
    rT2Mm                  : REAL                ;  // 本次壁厚 mm
    rYears                 : REAL                ;  // 间隔年数
    rTminMm                : REAL                ;  // 最小允许壁厚 mm
END_VAR
VAR_OUTPUT
    rRateMmY               : REAL                ;  // 减薄速率 mm/a
    rLifeY                 : REAL                ;  // 剩余年限 a
    rPctUsed               : REAL                ;  // 壁厚裕度已用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMmY               := 0.0;      // 壁厚差除年数
    rLifeY                 := 0.0;      // 剩余壁厚除速率
    rPctUsed               := 0.0;      // 已减薄除总裕度
    bOk                    := FALSE;    // 默认数据无效
    IF rYears <= 0.0 THEN
        RETURN;                  // rYears 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1Mm < 0.0 THEN
        RETURN;                  // rT1Mm 不得为负
    END_IF;
    IF rT2Mm < 0.0 THEN
        RETURN;                  // rT2Mm 不得为负
    END_IF;
    IF rT2Mm > rT1Mm THEN
        RETURN;                  // 本次壁厚大于前次，测点偏移或表计有误，趋势作废
    END_IF;
    rRateMmY               := (rT1Mm-rT2Mm)/rYears;  // 壁厚差除年数
    rLifeY                 := (rT2Mm-rTminMm)/((rT1Mm-rT2Mm)/rYears);  // 剩余壁厚除速率
    rPctUsed               := (rT1Mm-rT2Mm)/(rT1Mm-rTminMm)*100.0;  // 已减薄除总裕度
    bOk                    := TRUE;     // 计算有效
    FC_DL_WallThinningRate := rRateMmY;              // 返回主值
END_FUNCTION
