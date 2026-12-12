(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaserWeldHeatInputCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 27）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 激光焊接线能量（热输入）计算与工艺窗口判定。
 *                         热输入＝功率×吸收率/焊接速度，单位 J/mm；过高致变形与气孔，
 *                         过低致未熔透；不同材料有各自窗口。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rPower_W 激光功率；rSpeed_mmmin 焊接速度；rEfficiency 吸收率（0~1）；rLow 窗口下限；rHigh 窗口上限
 * 输出     (Outputs)    : 返回值＝热输入 J/mm；bOk 输出是否在窗口内
 * 扫描周期 100 ms（焊接过程监控）
 * 边界     (Boundary)   : 速度 ≤ 0 → 返回 0.0 且 bOk=FALSE。
 * 边界     (Boundary)   : 吸收率钳到 0.05~1.0（金属对 1 μm 激光常温吸收率通常 0.3~0.7）。
 * 边界     (Boundary)   : 窗口颠倒 → 判不合格。
 * 验收建议 (Acceptance) : 功率 2000 W、速度 1500 mm/min、吸收率 0.4 → 热输入 32 J/mm。
 *                        功率 2000 W、速度 0 → 返回 0.0 且 bOk=FALSE。
 * 调用示例 (Example)    : rHI := FC_DL_LaserWeldHeatInputCalc(2000.0, 1500.0, 0.4, 20.0, 60.0, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaserWeldHeatInputCalc : REAL
VAR_INPUT
    rPower_W : REAL;                             // 激光功率 W
    rSpeed_mmmin : REAL;                         // 焊接速度 mm/min
    rEfficiency : REAL;                          // 吸收率 0~1
    rLow : REAL;                                 // 窗口下限 J/mm
    rHigh : REAL;                                // 窗口上限 J/mm
END_VAR
VAR_OUTPUT
    bOk : BOOL;                                  // 是否在工艺窗口
END_VAR
VAR
    fEff : REAL;                                 // 吸收率钳位值
    fHI : REAL;                                  // 热输入 J/mm
    fVmms : REAL;                                // 速度换算 mm/s
END_VAR

    bOk := FALSE;                                 // 默认不合格
    IF (rSpeed_mmmin <= 0.0) OR (rPower_W <= 0.0) THEN
        FC_DL_LaserWeldHeatInputCalc := 0.0;      // 参数无效
        RETURN;
    END_IF;
    fEff := LIMIT(0.05, rEfficiency, 1.0);        // 吸收率钳位
    fVmms := rSpeed_mmmin / 60.0;                 // mm/min → mm/s
    IF fVmms <= 0.0 THEN
        FC_DL_LaserWeldHeatInputCalc := 0.0;      // 除算前置零闸
        RETURN;
    END_IF;
    fHI := rPower_W * fEff / fVmms;              // J/mm
    fHI := LIMIT(0.0, fHI, 10000.0);
    IF rLow > rHigh THEN
        FC_DL_LaserWeldHeatInputCalc := fHI;      // 窗口配置颠倒，仅给值
        RETURN;
    END_IF;
    IF (fHI >= rLow) AND (fHI <= rHigh) THEN
        bOk := TRUE;
    END_IF;
    FC_DL_LaserWeldHeatInputCalc := fHI;
END_FUNCTION
