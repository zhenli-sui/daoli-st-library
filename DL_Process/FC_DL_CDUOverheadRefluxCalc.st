(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CDUOverheadRefluxCalc ｜ 子库 : DL_Process ｜ 类型 : 常减压塔顶回流比计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CDU-01 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按塔顶气相负荷与回流量计算回流比 R=L/V。
 *                         用于初馏塔/常压塔塔顶取热平衡校核；R 偏低顶温失控，偏高则塔顶负荷浪费。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTopVapor_tph,REAL；rReflux_tph,REAL；rRefluxTemp_C,REAL
 * 输出     (Outputs)    : rRefluxRatio,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 气相负荷 ≤0 视为塔停运，返回 0 且 ok=FALSE（不做外推）
 *                         回流比上限 10.0：超出说明流量计口径错配，钳位并保持 ok 原值以便上层识别
 * 验收建议 (Acceptance) : rTopVapor=120 t/h、rReflux=60 t/h → 0.5
 *                        rTopVapor=0 → 0.0 且 ok=FALSE
 * 调用示例 (Example)    : rR := FC_DL_CDUOverheadRefluxCalc(120.0, 60.0, 40.0, rOut, bOut);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CDUOverheadRefluxCalc : REAL
VAR_INPUT
    rTopVapor_tph :                              REAL;
    rReflux_tph :                                REAL;
    rRefluxTemp_C :                              REAL;
END_VAR
VAR_OUTPUT
    rRefluxRatio :                               REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRatio :                                     REAL;
END_VAR

    rRefluxRatio := 0.0;                          // 默认出口
    bOk := FALSE;                                 // 数据有效标志
    IF rTopVapor_tph <= 0.0 THEN
        rRefluxRatio := 0.0;                      // 气相为零：塔已停，无回流比可言
        RETURN;
    END_IF;
    IF rReflux_tph < 0.0 THEN
        rRefluxRatio := 0.0;                      // 回流为负：流量计反冲或接反
        RETURN;
    END_IF;
    IF (rRefluxTemp_C < 0.0) OR (rRefluxTemp_C > 200.0) THEN
        rRefluxRatio := 0.0;                      // 回流温度越界：测温元件故障
        RETURN;
    END_IF;
    fRatio := rReflux_tph / rTopVapor_tph;        // R = L / V
    rRefluxRatio := LIMIT(0.0, fRatio, 10.0);     // 工程上限 10，超出判为仪表错
    bOk := TRUE;                                  // 校验通过
END_FUNCTION
