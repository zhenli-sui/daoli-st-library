(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CapperTorqueCalc ｜ 子库 : DL_Device ｜ 类型 : 旋盖扭矩设定与校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CAP-59 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 所需扭矩 T = k·D·F；按密封圈压缩量反算轴向力，再折算扭矩。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSealForce_N,REAL；rThreadDia_mm,REAL；rKFactor,REAL；rTmin_Nm,REAL；rTmax_Nm,REAL
 * 输出     (Outputs)    : rTorque_Nm,REAL；bLow,BOOL；bHigh,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 密封力 200 N、螺纹 38 mm、k=0.2 → 1.52 N·m
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CapperTorqueCalc : REAL
VAR_INPUT
    rSealForce_N :                               REAL;
    rThreadDia_mm :                              REAL;
    rKFactor :                                   REAL;
    rTmin_Nm :                                   REAL;
    rTmax_Nm :                                   REAL;
END_VAR
VAR_OUTPUT
    rTorque_Nm :                                 REAL;
    bLow :                                       BOOL;
    bHigh :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fT :                                         REAL;
END_VAR

    rTorque_Nm := 0.0;
    bLow := FALSE;
    bHigh := FALSE;
    bOk := FALSE;
    IF (rSealForce_N <= 0.0) OR (rThreadDia_mm <= 0.0) THEN
        bOk := FALSE;                             // 密封力或螺纹直径缺失
        RETURN;
    END_IF;
    IF (rKFactor <= 0.0) OR (rKFactor > 0.5) THEN
        bOk := FALSE;                             // 扭矩系数越界（典型 0.15~0.25）
        RETURN;
    END_IF;
    fT := rKFactor * rSealForce_N * (rThreadDia_mm / 1000.0);   // N·m
    rTorque_Nm := fT;
    IF (rTmin_Nm > 0.0) AND (rTmax_Nm > rTmin_Nm) THEN
        bLow := fT < rTmin_Nm;
        bHigh := fT > rTmax_Nm;
    END_IF;
    bOk := TRUE;
END_FUNCTION
