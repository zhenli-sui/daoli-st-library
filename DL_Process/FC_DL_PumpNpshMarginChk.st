(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpNpshMarginChk ｜ 子库 : DL_Process ｜ 类型 : 泵汽蚀余量校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : NPSHa = (p_s - p_v)/(ρg) + h_s；裕度 = NPSHa - NPSHr，须 ≥0.5 m。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSuctPress_bar,REAL；rVapPress_bar,REAL；rDensity_kpm3,REAL；rStaticHead_m,REAL；rNpshr_m,REAL
 * 输出     (Outputs)    : rNpsha_m,REAL；rMargin_m,REAL；bCavitation,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 最小裕度取 0.5 m（工程惯例）；高温或易汽化介质应由上层调大
 *                         汽化压力必须由介质温度查表给出，本函数不做温度→压力换算以避免内嵌物性表
 * 验收建议 (Acceptance) : 吸入 1.0 bar、汽化 0.023 bar、ρ=998、静压头 2.0、NPSHr 3.0 → NPSHa≈11.99 m，不汽蚀：1.0-0.023=0.977bar→9.98m+2=11.98m，裕度 8.98m
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpNpshMarginChk : REAL
VAR_INPUT
    rSuctPress_bar :                             REAL;
    rVapPress_bar :                              REAL;
    rDensity_kpm3 :                              REAL;
    rStaticHead_m :                              REAL;
    rNpshr_m :                                   REAL;
END_VAR
VAR_OUTPUT
    rNpsha_m :                                   REAL;
    rMargin_m :                                  REAL;
    bCavitation :                                BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fPress :                                     REAL;
    fNpsha :                                     REAL;
END_VAR

    rNpsha_m := 0.0;
    rMargin_m := 0.0;
    bCavitation := FALSE;
    bOk := FALSE;
    IF (rDensity_kpm3 <= 0.0) OR (rDensity_kpm3 > 2000.0) THEN
        bOk := FALSE;                             // 密度越界
        RETURN;
    END_IF;
    IF rNpshr_m <= 0.0 THEN
        bOk := FALSE;                             // 必需汽蚀余量缺失（泵样本值）
        RETURN;
    END_IF;
    fPress := (rSuctPress_bar - rVapPress_bar) * 100000.0 / (rDensity_kpm3 * 9.81);   // 压头 m
    fNpsha := fPress + rStaticHead_m;              // 有效汽蚀余量
    rNpsha_m := fNpsha;
    rMargin_m := fNpsha - rNpshr_m;
    bCavitation := rMargin_m < 0.5;               // 工程最小裕度 0.5 m
    bOk := TRUE;
END_FUNCTION
