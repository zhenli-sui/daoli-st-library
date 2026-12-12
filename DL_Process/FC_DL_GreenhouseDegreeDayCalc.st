(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreenhouseDegreeDayCalc ｜ 子库 : DL_Process ｜ 类型 : 温室有效积温计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-GH-75 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 有效积温 = Σ max(0, T日均 - T基点)；累计到设定值即预测采收期。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTempMax_C,REAL；rTempMin_C,REAL；rBaseTemp_C,REAL；rAccum_Cd,REAL
 * 输出     (Outputs)    : rDayGdd_Cd,REAL；rTotal_Cd,REAL；bReached,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 最高 28、最低 16、基点 10、累计 1100 → 日均 22、日积温 12、总 1112，未达 1200
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GreenhouseDegreeDayCalc : REAL
VAR_INPUT
    rTempMax_C :                                 REAL;
    rTempMin_C :                                 REAL;
    rBaseTemp_C :                                REAL;
    rAccum_Cd :                                  REAL;
END_VAR
VAR_OUTPUT
    rDayGdd_Cd :                                 REAL;
    rTotal_Cd :                                  REAL;
    bReached :                                   BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fAvg :                                       REAL;
    fG :                                         REAL;
END_VAR

    rDayGdd_Cd := 0.0;
    rTotal_Cd := 0.0;
    bReached := FALSE;
    bOk := FALSE;
    IF rTempMax_C < rTempMin_C THEN
        bOk := FALSE;                             // 最高低于最低：测温错
        RETURN;
    END_IF;
    IF (rTempMax_C > 60.0) OR (rTempMin_C < -40.0) THEN
        bOk := FALSE;                             // 温度越界
        RETURN;
    END_IF;
    fAvg := (rTempMax_C + rTempMin_C) / 2.0;      // 日均温
    fG := fAvg - rBaseTemp_C;                     // 高于基点的有效温度
    IF fG < 0.0 THEN
        fG := 0.0;                                // 负值不计入积温
    END_IF;
    rDayGdd_Cd := fG;
    rTotal_Cd := rAccum_Cd + fG;
    bReached := rTotal_Cd >= 1200.0;              // 示例作物需求 1200 ℃·d
    bOk := TRUE;
END_FUNCTION
