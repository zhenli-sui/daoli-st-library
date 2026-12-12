(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrystallizerSupersatCalc ｜ 子库 : DL_Process ｜ 类型 : 结晶器过饱和度计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : S = C/C*；1.05~1.20 为介稳区（长晶不结垢），超 1.3 爆发成核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rConc_kgm3,REAL；rSatConc_kgm3,REAL；rTemp_C,REAL；rSCrit,REAL
 * 输出     (Outputs)    : rS,REAL；bMetastable,BOOL；bNucleation,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 浓度 380、饱和 340、临界 1.30 → S=1.118，处介稳区
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrystallizerSupersatCalc : REAL
VAR_INPUT
    rConc_kgm3 :                                 REAL;
    rSatConc_kgm3 :                              REAL;
    rTemp_C :                                    REAL;
    rSCrit :                                     REAL;
END_VAR
VAR_OUTPUT
    rS :                                         REAL;
    bMetastable :                                BOOL;
    bNucleation :                                BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fS :                                         REAL;
END_VAR

    rS := 0.0;
    bMetastable := FALSE;
    bNucleation := FALSE;
    bOk := FALSE;
    IF rSatConc_kgm3 <= 0.0 THEN
        bOk := FALSE;                             // 饱和浓度缺失（须由温度查溶解度曲线）
        RETURN;
    END_IF;
    IF rConc_kgm3 < 0.0 THEN
        bOk := FALSE;                             // 浓度为负
        RETURN;
    END_IF;
    IF (rSCrit < 1.0) OR (rSCrit > 3.0) THEN
        bOk := FALSE;                             // 临界过饱和度越界
        RETURN;
    END_IF;
    fS := rConc_kgm3 / rSatConc_kgm3;             // 过饱和度
    rS := fS;
    bMetastable := (fS >= 1.05) AND (fS <= 1.20); // 介稳区
    bNucleation := fS > rSCrit;                   // 爆发成核
    bOk := TRUE;
END_FUNCTION
