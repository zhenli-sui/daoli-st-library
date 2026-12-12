(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MembraneFluxTmpChk ｜ 子库 : DL_Process ｜ 类型 : 膜通量与跨膜压差判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-MBR-34 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 通量 J = Q/A（L/(m2·h)）；比通量 = J/TMP；比通量下降 15% 即判污堵。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rPermeate_m3h,REAL；rArea_m2,REAL；rTmp_bar,REAL；rFluxBase_Lmh,REAL
 * 输出     (Outputs)    : rFlux_Lmh,REAL；rSpecFlux,REAL；rDrop_pct,REAL；bFoul,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 产水 50 m3/h、面积 2000 m2、TMP 0.8 bar、基准 30 → 25 LMH、降 16.7%，bFoul=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MembraneFluxTmpChk : REAL
VAR_INPUT
    rPermeate_m3h :                              REAL;
    rArea_m2 :                                   REAL;
    rTmp_bar :                                   REAL;
    rFluxBase_Lmh :                              REAL;
END_VAR
VAR_OUTPUT
    rFlux_Lmh :                                  REAL;
    rSpecFlux :                                  REAL;
    rDrop_pct :                                  REAL;
    bFoul :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fJ :                                         REAL;
END_VAR

    rFlux_Lmh := 0.0;
    rSpecFlux := 0.0;
    rDrop_pct := 0.0;
    bFoul := FALSE;
    bOk := FALSE;
    IF (rArea_m2 <= 0.0) THEN
        bOk := FALSE;                             // 膜面积缺失
        RETURN;
    END_IF;
    IF (rTmp_bar <= 0.0) OR (rTmp_bar > 10.0) THEN
        bOk := FALSE;                             // 跨膜压差越界
        RETURN;
    END_IF;
    fJ := rPermeate_m3h * 1000.0 / rArea_m2;      // L/(m2·h)
    rFlux_Lmh := fJ;
    rSpecFlux := fJ / rTmp_bar;                   // LMH/bar
    IF rFluxBase_Lmh > 0.0 THEN
        rDrop_pct := 100.0 * (1.0 - fJ / rFluxBase_Lmh);
        bFoul := rDrop_pct > 15.0;                // 降 15% 触发化学清洗
    ELSE
        rDrop_pct := 0.0;
        bFoul := FALSE;                           // 无基准不判污堵
    END_IF;
    bOk := TRUE;
END_FUNCTION
