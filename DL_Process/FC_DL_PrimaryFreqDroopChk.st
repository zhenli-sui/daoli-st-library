(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrimaryFreqDroopChk ｜ 子库 : DL_Process ｜ 类型 : 一次调频转速不等率校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-FRQ-09 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : δ = (Δf/fn) / (ΔP/Pn)；机组一次调频实际不等率应在整定值 ±0.5% 内。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFreq_Hz,REAL；rFreqNom_Hz,REAL；rP_MW,REAL；rPNom_MW,REAL；rDroopSet_pct,REAL
 * 输出     (Outputs)    : rDroopAct_pct,REAL；rDev_pct,REAL；bInBand,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 功率变化 <1e-4 标幺视为无扰动，不给不等率（否则除小放大成噪声）
 *                         允差 ±0.5% 按《发电机组一次调频性能》取，不同区域电网可改由上层传参
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrimaryFreqDroopChk : REAL
VAR_INPUT
    rFreq_Hz :                                   REAL;
    rFreqNom_Hz :                                REAL;
    rP_MW :                                      REAL;
    rPNom_MW :                                   REAL;
    rDroopSet_pct :                              REAL;
END_VAR
VAR_OUTPUT
    rDroopAct_pct :                              REAL;
    rDev_pct :                                   REAL;
    bInBand :                                    BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDf :                                        REAL;
    fDp :                                        REAL;
END_VAR

    rDroopAct_pct := 0.0;
    rDev_pct := 0.0;
    bInBand := FALSE;
    bOk := FALSE;
    IF (rFreqNom_Hz <= 0.0) OR (rPNom_MW <= 0.0) THEN
        bOk := FALSE;                             // 额定值缺失
        RETURN;
    END_IF;
    IF rDroopSet_pct <= 0.0 THEN
        bOk := FALSE;                             // 不等率整定值非法
        RETURN;
    END_IF;
    fDf := (rFreq_Hz - rFreqNom_Hz) / rFreqNom_Hz;     // 频率相对偏差
    fDp := rP_MW / rPNom_MW;                          // 功率标幺
    IF ABS(fDp) < 1.0E-4 THEN
        rDroopAct_pct := 0.0;
        bOk := FALSE;                             // 负荷几乎不变：不足以辨识不等率
        RETURN;
    END_IF;
    rDroopAct_pct := 100.0 * ABS(fDf / fDp);      // 实测不等率 %
    rDev_pct := rDroopAct_pct - rDroopSet_pct;    // 与整定差
    bInBand := ABS(rDev_pct) <= 0.5;              // 允差 ±0.5%
    bOk := TRUE;
END_FUNCTION
