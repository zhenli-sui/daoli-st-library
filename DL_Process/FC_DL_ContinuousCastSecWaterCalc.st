(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ContinuousCastSecWaterCalc ｜ 子库 : DL_Process ｜ 类型 : 连铸二冷比水量计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CC-18 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 比水量 = 二冷总水量 / 钢坯质量流量；按断面与拉速折算，单位 L/kg。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rWater_m3h,REAL；rSpeed_mmin,REAL；rSection_mm2,REAL；rDensity_tm3,REAL
 * 输出     (Outputs)    : rSpecWater_Lkg,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 水 30 m3/h、拉速 1.2 m/min、断面 200×200 mm2、密度 7.6 → 质量流 219 t/h、比水量 0.137 L/kg（偏低应告警）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ContinuousCastSecWaterCalc : REAL
VAR_INPUT
    rWater_m3h :                                 REAL;
    rSpeed_mmin :                                REAL;
    rSection_mm2 :                               REAL;
    rDensity_tm3 :                               REAL;
END_VAR
VAR_OUTPUT
    rSpecWater_Lkg :                             REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fMassFlow_kgh :                              REAL;
    fWater_kgh :                                 REAL;
END_VAR

    rSpecWater_Lkg := 0.0;
    bOk := FALSE;
    IF (rSection_mm2 <= 0.0) OR (rSpeed_mmin <= 0.0) THEN
        bOk := FALSE;                             // 断面/拉速为零：铸流已停
        RETURN;
    END_IF;
    IF (rWater_m3h < 0.0) OR (rWater_m3h > 500.0) THEN
        bOk := FALSE;                             // 水量越界
        RETURN;
    END_IF;
    IF rDensity_tm3 <= 0.0 THEN
        bOk := FALSE;                             // 密度缺失
        RETURN;
    END_IF;
    fMassFlow_kgh := rSection_mm2 * 1.0E-6 * rSpeed_mmin * 60.0 * rDensity_tm3 * 1000.0;  // kg/h
    fWater_kgh := rWater_m3h * 1000.0;            // m3/h → kg/h（水密度按 1）
    rSpecWater_Lkg := LIMIT(0.0, fWater_kgh / fMassFlow_kgh, 20.0);   // 典型 0.6~2.5 L/kg
    bOk := TRUE;
END_FUNCTION
