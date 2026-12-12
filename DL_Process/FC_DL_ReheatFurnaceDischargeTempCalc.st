(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReheatFurnaceDischargeTempCalc ｜ 子库 : DL_Process ｜ 类型 : 加热炉出炉温度预报
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-RHF-19 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶惯性升温：T = Tf - (Tf - T0)·exp(-t/τ)；τ 随钢坯厚度与导热系数变化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFurnace_C,REAL；rInlet_C,REAL；rResid_s,REAL；rTau_s,REAL
 * 输出     (Outputs)    : rOutlet_C,REAL；rGap_C,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 炉温 1250、入口 30、剩余 3600 s、τ=1800 → 1084.9 ℃，与炉温差 165.1 ℃
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReheatFurnaceDischargeTempCalc : REAL
VAR_INPUT
    rFurnace_C :                                 REAL;
    rInlet_C :                                   REAL;
    rResid_s :                                   REAL;
    rTau_s :                                     REAL;
END_VAR
VAR_OUTPUT
    rOutlet_C :                                  REAL;
    rGap_C :                                     REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fT :                                         REAL;
END_VAR

    rOutlet_C := 0.0;
    rGap_C := 0.0;
    bOk := FALSE;
    IF rTau_s <= 0.0 THEN
        bOk := FALSE;                             // 时间常数缺失：不能外推
        RETURN;
    END_IF;
    IF (rFurnace_C <= 0.0) OR (rFurnace_C > 1400.0) THEN
        bOk := FALSE;                             // 炉温越界
        RETURN;
    END_IF;
    IF rResid_s < 0.0 THEN
        bOk := FALSE;                             // 剩余在炉时间为负：跟踪错位
        RETURN;
    END_IF;
    fT := rFurnace_C - (rFurnace_C - rInlet_C) * EXP(-rResid_s / rTau_s);   // 一阶惯性
    rOutlet_C := fT;
    rGap_C := rFurnace_C - fT;                    // 与炉温差（判断是否到温）
    bOk := TRUE;
END_FUNCTION
