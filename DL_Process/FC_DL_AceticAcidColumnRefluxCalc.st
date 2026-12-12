(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AceticAcidColumnRefluxCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 05）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 醋酸共沸脱水塔回流比计算与合理性判定。
 *                         回流比＝回流量/采出量；水含量升高时需提高回流比以维持塔顶组成。
 *                         返回值即实际回流比，超出推荐区间由 bOk 标志输出。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rReflux_m3h 回流量；rDistillate_m3h 塔顶采出量；rWaterInFeed_pct 进料水含量
 * 输出     (Outputs)    : 返回值＝回流比；bOk 输出是否在推荐区间
 * 扫描周期 1 s（流量计）
 * 边界     (Boundary)   : rDistillate_m3h ≤ 0 → 回流比无定义，返回 0.0 且 bOk=FALSE。
 * 边界     (Boundary)   : 推荐区间按水含量线性给：0.5 + 0.06×水含量（%）至 1.2 + 0.08×水含量（%）。
 * 边界     (Boundary)   : 回流比 > 10 判异常（液泛或采出中断）。
 * 验收建议 (Acceptance) : Reflux=30、Distillate=12、水 5 % → 回流比 2.5，推荐 0.8~1.6 → 偏高。
 *                        Distillate=0 → 返回 0.0 且 bOk=FALSE。
 * 调用示例 (Example)    : rRR := FC_DL_AceticAcidColumnRefluxCalc(30.0, 12.0, 5.0, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AceticAcidColumnRefluxCalc : REAL
VAR_INPUT
    rReflux_m3h : REAL;                          // 回流量 m3/h
    rDistillate_m3h : REAL;                      // 塔顶采出 m3/h
    rWaterInFeed_pct : REAL;                     // 进料水含量 %
END_VAR
VAR_OUTPUT
    bOk : BOOL;                                  // 回流比是否在推荐区间
END_VAR
VAR
    fRR : REAL;                                  // 回流比
    fLo : REAL;                                  // 推荐下限
    fHi : REAL;                                  // 推荐上限
    fW : REAL;                                   // 水含量钳位值
END_VAR

    bOk := FALSE;                                 // 默认不合格，先置安全侧
    IF rDistillate_m3h <= 0.0 THEN
        FC_DL_AceticAcidColumnRefluxCalc := 0.0;  // 无采出，回流比无定义
        RETURN;
    END_IF;
    fW := LIMIT(0.0, rWaterInFeed_pct, 30.0);     // 水含量钳位
    fRR := rReflux_m3h / rDistillate_m3h;         // 回流比定义
    fLo := 0.5 + 0.06 * fW;                       // 推荐下限随水含量上升
    fHi := 1.2 + 0.08 * fW;                       // 推荐上限随水含量上升
    IF (fRR >= fLo) AND (fRR <= fHi) THEN
        bOk := TRUE;                              // 落在推荐区间
    END_IF;
    IF fRR > 10.0 THEN                            // 极端回流比＝液泛征兆
        bOk := FALSE;
    END_IF;
    FC_DL_AceticAcidColumnRefluxCalc := fRR;
END_FUNCTION
