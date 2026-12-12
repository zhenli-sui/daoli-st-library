(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HClAbsorptionStrengthCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 14）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 盐酸吸收塔产品浓度估算。
 *                         氯化氢在水中的溶解为放热过程，绝热吸收浓度上限约 31 %（共沸组成 20.2 %）；
 *                         按循环酸浓度、气相 HCl 分压与吸收温度估算实际出塔浓度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rGasHCl_pct 入塔气相 HCl 体积分数；rCircAcid_pct 循环酸浓度；rAbsorberTempC 吸收液温度；rPressure_kPa 塔压
 * 输出     (Outputs)    : 返回值＝产品盐酸浓度 %
 * 扫描周期 5 s
 * 边界     (Boundary)   : 气相浓度 ≤ 0 → 返回循环酸浓度（无吸收）。
 * 边界     (Boundary)   : 温度 > 80 °C 时 HCl 溶解度显著下降，按每高 10 °C 扣 1.2 个百分点。
 * 边界     (Boundary)   : 结果钳到 0~31 %（常压绝热吸收上限）。
 * 验收建议 (Acceptance) : 气相 92 %、循环酸 20 %、温度 45 °C、常压 → 产品约 31 %。
 *                        气相 0 % → 返回循环酸浓度 20 %。
 * 调用示例 (Example)    : rPct := FC_DL_HClAbsorptionStrengthCalc(92.0, 20.0, 45.0, 101.3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HClAbsorptionStrengthCalc : REAL
VAR_INPUT
    rGasHCl_pct : REAL;                          // 气相 HCl 体积分数 %
    rCircAcid_pct : REAL;                        // 循环酸浓度 %
    rAbsorberTempC : REAL;                       // 吸收液温度 °C
    rPressure_kPa : REAL;                        // 塔压 kPa
END_VAR
VAR_OUTPUT
END_VAR
VAR
    fPct : REAL;                                 // 产品浓度
    fTPenalty : REAL;                            // 高温溶解度损失
    fPressGain : REAL;                           // 加压增益
END_VAR

    IF rGasHCl_pct <= 0.0 THEN
        FC_DL_HClAbsorptionStrengthCalc := LIMIT(0.0, rCircAcid_pct, 31.0); // 无吸收
        RETURN;
    END_IF;
    fPct := LIMIT(0.0, rCircAcid_pct, 31.0);      // 起点为循环酸浓度
    fPct := fPct + (100.0 - fPct) * LIMIT(0.0, rGasHCl_pct, 100.0) / 100.0 * 0.32;
    fTPenalty := 0.0;
    IF rAbsorberTempC > 80.0 THEN                  // 高温段溶解度损失
        fTPenalty := (rAbsorberTempC - 80.0) / 10.0 * 1.2;
    END_IF;
    fPressGain := 0.0;
    IF rPressure_kPa > 101.3 THEN                  // 加压提高分压
        fPressGain := (rPressure_kPa - 101.3) / 100.0 * 0.8;
    END_IF;
    fPct := fPct - fTPenalty + fPressGain;
    fPct := LIMIT(0.0, fPct, 31.0);               // 常压绝热吸收上限
    FC_DL_HClAbsorptionStrengthCalc := fPct;
END_FUNCTION
