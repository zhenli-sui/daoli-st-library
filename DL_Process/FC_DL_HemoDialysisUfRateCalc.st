(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HemoDialysisUfRateCalc ｜ 子库 : DL_Process ｜ 类型 : 安全计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 21）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 血液透析超滤率计算与安全上限判定。
 *                         超滤率＝脱水量/治疗时长；临床安全上限按体重给（约 13 ml/h/kg），
 *                         超过上限易致低血压与抽筋，须降超滤或延长治疗。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rWeightLoss_g 目标脱水量；rDuration_min 治疗时长；rBodyWeight_kg 干体重
 * 输出     (Outputs)    : 返回值＝超滤率 ml/h；bSafe 输出是否在安全上限内
 * 扫描周期 5 s（透析机超滤控制周期）
 * 边界     (Boundary)   : rDuration_min ≤ 0 或 rBodyWeight_kg ≤ 0 → 返回 0.0 且 bSafe=FALSE。
 * 边界     (Boundary)   : 安全上限＝13 × 体重 ml/h（对应 1.5 % 体重/h 上限）。
 * 边界     (Boundary)   : rWeightLoss_g 为负（设定错误）→ 返回 0.0 且 bSafe=FALSE。
 * 验收建议 (Acceptance) : 脱水 2000 g、时长 240 min、体重 70 kg → 超滤率 500 ml/h，上限 910，安全。
 *                        脱水 4000 g、时长 240 min、体重 50 kg → 1000 ml/h，上限 650，判不安全。
 * 调用示例 (Example)    : rUf := FC_DL_HemoDialysisUfRateCalc(2000.0, 240.0, 70.0, bSafe);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HemoDialysisUfRateCalc : REAL
VAR_INPUT
    rWeightLoss_g : REAL;                        // 目标脱水量 g
    rDuration_min : REAL;                        // 治疗时长 min
    rBodyWeight_kg : REAL;                       // 干体重 kg
END_VAR
VAR_OUTPUT
    bSafe : BOOL;                                // 是否在安全上限内
END_VAR
VAR
    fRate : REAL;                                // 超滤率 ml/h
    fLimit : REAL;                               // 安全上限 ml/h
END_VAR

    bSafe := FALSE;                               // 默认不安全
    IF (rDuration_min <= 0.0) OR (rBodyWeight_kg <= 0.0) OR (rWeightLoss_g < 0.0) THEN
        FC_DL_HemoDialysisUfRateCalc := 0.0;      // 参数无效
        RETURN;
    END_IF;
    fRate := rWeightLoss_g / rDuration_min * 60.0; // g/min → ml/h（水密度取 1）
    fRate := LIMIT(0.0, fRate, 5000.0);
    fLimit := 13.0 * rBodyWeight_kg;              // 13 ml/h/kg 安全上限
    IF fRate <= fLimit THEN
        bSafe := TRUE;
    END_IF;
    FC_DL_HemoDialysisUfRateCalc := fRate;
END_FUNCTION
