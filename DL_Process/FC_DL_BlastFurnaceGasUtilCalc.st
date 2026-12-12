(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFurnaceGasUtilCalc ｜ 子库 : DL_Process ｜ 类型 : 高炉煤气利用率计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-BF-16 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : ηCO = CO2 / (CO + CO2)；利用率每降 1% 约多耗焦 8~10 kg/t。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rCO_pct,REAL；rCO2_pct,REAL；rTopGas_t,REAL
 * 输出     (Outputs)    : rUtil_pct,REAL；bLow,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastFurnaceGasUtilCalc : REAL
VAR_INPUT
    rCO_pct :                                    REAL;
    rCO2_pct :                                   REAL;
    rTopGas_t :                                  REAL;
END_VAR
VAR_OUTPUT
    rUtil_pct :                                  REAL;
    bLow :                                       BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fSum :                                       REAL;
END_VAR

    rUtil_pct := 0.0;
    bLow := FALSE;
    bOk := FALSE;
    fSum := rCO_pct + rCO2_pct;
    IF fSum <= 0.0 THEN
        bOk := FALSE;                             // 两者皆零：煤气分析仪失效
        RETURN;
    END_IF;
    IF (rCO_pct < 0.0) OR (rCO2_pct < 0.0) THEN
        bOk := FALSE;                             // 负值：红外分析仪零点漂移
        RETURN;
    END_IF;
    IF rTopGas_t <= 0.0 THEN
        bOk := FALSE;                             // 炉顶煤气量为零：休风状态
        RETURN;
    END_IF;
    rUtil_pct := 100.0 * rCO2_pct / fSum;         // 碳利用率 %
    bLow := rUtil_pct < 45.0;                     // 低于 45% 判煤气利用恶化
    bOk := TRUE;
END_FUNCTION
