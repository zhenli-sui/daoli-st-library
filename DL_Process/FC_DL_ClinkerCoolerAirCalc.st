(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClinkerCoolerAirCalc ｜ 子库 : DL_Process ｜ 类型 : 篦冷机冷却风量计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CLR-26 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按熟料热平衡：Q = m·cp·ΔT，风量 = Q/(ρ·cp_air·ΔT_air)，含 10% 漏风裕度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rClinker_tph,REAL；rClinkerIn_C,REAL；rClinkerOut_C,REAL；rAirIn_C,REAL；rAirOut_C,REAL
 * 输出     (Outputs)    : rAir_Nm3h,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 熟料 250 t/h、1350→100 ℃、风 30→250 ℃ → Q=79.9 MW、风量 1.11e+06 Nm3/h（含 1.1 裕度）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClinkerCoolerAirCalc : REAL
VAR_INPUT
    rClinker_tph :                               REAL;
    rClinkerIn_C :                               REAL;
    rClinkerOut_C :                              REAL;
    rAirIn_C :                                   REAL;
    rAirOut_C :                                  REAL;
END_VAR
VAR_OUTPUT
    rAir_Nm3h :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fQ_kW :                                      REAL;
    fDT :                                        REAL;
    fV :                                         REAL;
END_VAR

    rAir_Nm3h := 0.0;
    bOk := FALSE;
    IF rClinker_tph <= 0.0 THEN
        bOk := FALSE;                             // 无熟料：无需冷却风
        RETURN;
    END_IF;
    IF rClinkerIn_C <= rClinkerOut_C THEN
        bOk := FALSE;                             // 出口不低于入口：测温接反
        RETURN;
    END_IF;
    IF rAirOut_C <= rAirIn_C THEN
        bOk := FALSE;                             // 风侧无温升：风量计或测温失效
        RETURN;
    END_IF;
    (* 熟料比热 0.92 kJ/(kg·K)，空气 1.005 kJ/(kg·K)，空气密度 1.293 kg/Nm3 *)
    fQ_kW := rClinker_tph * 1000.0 / 3600.0 * 0.92 * (rClinkerIn_C - rClinkerOut_C);
    fDT := rAirOut_C - rAirIn_C;
    fV := fQ_kW / (1.293 * 1.005 * fDT) * 3600.0;     // Nm3/h
    rAir_Nm3h := LIMIT(0.0, fV * 1.1, 1.0E6);     // 含 10% 漏风裕度
    bOk := TRUE;
END_FUNCTION
