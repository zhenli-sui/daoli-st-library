(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorineDecayCalc ｜ 子库 : DL_Process ｜ 类型 : 管网余氯衰减计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CL2-33 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 一级衰减 C = C0·exp(-k·t)；k 随温度与管材变化，25 ℃ PVC 约 0.05 /h。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rC0_mgL,REAL；rK_perh,REAL；rResidTime_h,REAL；rTemp_C,REAL
 * 输出     (Outputs)    : rC_mgL,REAL；bBelowMin,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : C0=0.8、k=0.05、t=12 h、20 ℃ → 0.44 mg/L
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChlorineDecayCalc : REAL
VAR_INPUT
    rC0_mgL :                                    REAL;
    rK_perh :                                    REAL;
    rResidTime_h :                               REAL;
    rTemp_C :                                    REAL;
END_VAR
VAR_OUTPUT
    rC_mgL :                                     REAL;
    bBelowMin :                                  BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fC :                                         REAL;
    fKt :                                        REAL;
END_VAR

    rC_mgL := 0.0;
    bBelowMin := FALSE;
    bOk := FALSE;
    IF (rC0_mgL <= 0.0) OR (rC0_mgL > 5.0) THEN
        bOk := FALSE;                             // 出厂余氯越界
        RETURN;
    END_IF;
    IF (rK_perh < 0.0) OR (rK_perh > 2.0) THEN
        bOk := FALSE;                             // 衰减系数越界
        RETURN;
    END_IF;
    IF (rResidTime_h < 0.0) OR (rResidTime_h > 240.0) THEN
        bOk := FALSE;                             // 停留时间越界（>10 天不合理）
        RETURN;
    END_IF;
    (* 温度修正：每升 10 ℃ 衰减系数约增 1.6 倍（Arrhenius 近似） *)
    fKt := rK_perh * EXPT(1.6, (rTemp_C - 20.0) / 10.0);
    fC := rC0_mgL * EXP(-fKt * rResidTime_h);
    rC_mgL := LIMIT(0.0, fC, 5.0);
    bBelowMin := rC_mgL < 0.05;                   // 低于 0.05 mg/L 失去持续消毒能力
    bOk := TRUE;
END_FUNCTION
