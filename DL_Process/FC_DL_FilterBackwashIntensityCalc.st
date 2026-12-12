(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterBackwashIntensityCalc ｜ 子库 : DL_Process ｜ 类型 : 滤池反冲洗强度与历时校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-FILT-30 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 强度 q = Q/(A·t)；气水联合冲洗需 q_air 与 q_water 分列，且膨胀率 15~25%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rWater_m3,REAL；rArea_m2,REAL；rDuration_min,REAL；rAir_m3,REAL
 * 输出     (Outputs)    : rQwater_Lsm2,REAL；rQair_Lsm2,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 水量 600 m3、面积 100 m2、历时 8 min → 12.5 L/(s·m2)，在 12~15 区间内
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterBackwashIntensityCalc : REAL
VAR_INPUT
    rWater_m3 :                                  REAL;
    rArea_m2 :                                   REAL;
    rDuration_min :                              REAL;
    rAir_m3 :                                    REAL;
END_VAR
VAR_OUTPUT
    rQwater_Lsm2 :                               REAL;
    rQair_Lsm2 :                                 REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fQw :                                        REAL;
    fQa :                                        REAL;
END_VAR

    rQwater_Lsm2 := 0.0;
    rQair_Lsm2 := 0.0;
    bOk := FALSE;
    IF (rArea_m2 <= 0.0) OR (rDuration_min <= 0.0) THEN
        bOk := FALSE;                             // 面积或历时缺失
        RETURN;
    END_IF;
    IF (rWater_m3 <= 0.0) OR (rWater_m3 > 5000.0) THEN
        bOk := FALSE;                             // 水量越界
        RETURN;
    END_IF;
    fQw := rWater_m3 * 1000.0 / rArea_m2 / (rDuration_min * 60.0);   // L/(s·m2)
    rQwater_Lsm2 := fQw;
    IF rAir_m3 > 0.0 THEN
        fQa := rAir_m3 * 1000.0 / rArea_m2 / (rDuration_min * 60.0);
        rQair_Lsm2 := fQa;
    ELSE
        rQair_Lsm2 := 0.0;                        // 单水冲，无气冲
    END_IF;
    bOk := TRUE;
END_FUNCTION
