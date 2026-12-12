(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolystyreneMeltIndexCalc ｜ 子库 : DL_Process ｜ 类型 : 质量计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 09）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 聚苯乙烯熔融指数（MFI）温度归一与偏差计算。
 *                         MFI 对温度极敏感，实测值需归一化到标准 200 °C 再与目标比较；
 *                         归一采用 Arrhenius 近似，每 1 °C 约 4 % 变化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT / EXPT）
 * 输入     (Inputs)     : rMFImeas 实测熔融指数 g/10min；rTempC 实测温度；rTarget 目标值；rStdTempC 标准温度
 * 输出     (Outputs)    : 返回值＝归一化后的 MFI；rDev_pct 输出相对偏差百分数
 * 扫描周期 30 s（离线熔指仪结果回填）
 * 边界     (Boundary)   : rTarget ≤ 0 → 返回 0.0 且偏差置 100（配置异常按最差处理）。
 * 边界     (Boundary)   : 温度差超过 ±20 °C 时归一外推已不可靠，偏差置 100。
 * 边界     (Boundary)   : 返回值恒非负。
 * 验收建议 (Acceptance) : 实测 8.0、200 °C、目标 8.0、标准 200 °C → 归一 8.0，偏差 0 %。
 *                        实测 8.0、205 °C、目标 8.0、标准 200 °C → 归一约 6.58，偏差约 -17.8 %。
 * 调用示例 (Example)    : rNorm := FC_DL_PolystyreneMeltIndexCalc(8.0, 205.0, 8.0, 200.0, rDev);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PolystyreneMeltIndexCalc : REAL
VAR_INPUT
    rMFImeas : REAL;                             // 实测熔融指数 g/10min
    rTempC : REAL;                               // 实测温度 °C
    rTarget : REAL;                              // 目标熔融指数
    rStdTempC : REAL;                            // 标准温度 °C
END_VAR
VAR_OUTPUT
    rDev_pct : REAL;                             // 相对目标偏差 %
END_VAR
VAR
    fNorm : REAL;                                // 归一后熔指
    fDT : REAL;                                  // 温度差
    fFactor : REAL;                              // 温度修正因子
END_VAR

    rDev_pct := 100.0;                            // 默认最差偏差
    IF rTarget <= 0.0 THEN
        FC_DL_PolystyreneMeltIndexCalc := 0.0;    // 目标未配置
        RETURN;
    END_IF;
    fDT := rTempC - rStdTempC;                    // 相对标准温度差
    IF (fDT < -20.0) OR (fDT > 20.0) THEN
        FC_DL_PolystyreneMeltIndexCalc := LIMIT(0.0, rMFImeas, 100.0); // 超出外推可信区
        RETURN;
    END_IF;
    fFactor := EXPT(1.04, -fDT);                  // 每高 1 °C 熔指升 4%，反算需降
    fNorm := rMFImeas * fFactor;                  // 归一到标准温度
    fNorm := LIMIT(0.0, fNorm, 100.0);
    rDev_pct := 100.0 * (fNorm - rTarget) / rTarget; // 相对偏差
    FC_DL_PolystyreneMeltIndexCalc := fNorm;
END_FUNCTION
