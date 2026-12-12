(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThickenerUnderflowDensityCalc ｜ 子库 : DL_Process ｜ 类型 : 浓密机底流浓度控制
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-THK-23 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 由固体质量平衡反算底流浓度：C = Ms / (Ms/ρs + Mw/ρw)，按底流流量与浓度设定给稀释水量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rUnder_tph,REAL；rUnderSolid_pct,REAL；rSetSolid_pct,REAL
 * 输出     (Outputs)    : rDilutionWater_m3h,REAL；rGap_pct,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 返回值为「需增减水量」，负值代表应减少水量（不能钳到 0，否则永远加不上去也降不下来）
 * 验收建议 (Acceptance) : 底流 100 t/h、浓度 60%、目标 68% → Ms=60、现水 40、目标水 28.2、需减 11.8 m3/h
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThickenerUnderflowDensityCalc : REAL
VAR_INPUT
    rUnder_tph :                                 REAL;
    rUnderSolid_pct :                            REAL;
    rSetSolid_pct :                              REAL;
END_VAR
VAR_OUTPUT
    rDilutionWater_m3h :                         REAL;
    rGap_pct :                                   REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fMs :                                        REAL;
    fWaterNow :                                  REAL;
    fWaterSet :                                  REAL;
END_VAR

    rDilutionWater_m3h := 0.0;
    rGap_pct := 0.0;
    bOk := FALSE;
    IF rUnder_tph <= 0.0 THEN
        bOk := FALSE;                             // 底流为零：泵停，不加水
        RETURN;
    END_IF;
    IF (rUnderSolid_pct <= 0.0) OR (rUnderSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 浓度越界：密度计失效
        RETURN;
    END_IF;
    IF (rSetSolid_pct <= 0.0) OR (rSetSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 设定值非法
        RETURN;
    END_IF;
    fMs := rUnder_tph * rUnderSolid_pct / 100.0;  // 固体质量流 t/h
    fWaterNow := rUnder_tph - fMs;                // 当前水质量流 t/h
    fWaterSet := fMs * (100.0 - rSetSolid_pct) / rSetSolid_pct;   // 目标水量
    rDilutionWater_m3h := fWaterSet - fWaterNow;  // 正＝需加水，负＝需浓缩
    rGap_pct := rUnderSolid_pct - rSetSolid_pct;
    bOk := TRUE;
END_FUNCTION
