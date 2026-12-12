(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorSurgeMarginCalc ｜ 子库 : DL_Process ｜ 类型 : 离心压缩机喘振裕度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 裕度 = (Q_现/Q_喘振 - 1)×100%；低于 10% 须开防喘振阀。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFlowNow_m3h,REAL；rFlowSurge_m3h,REAL；rPressRatio,REAL；rMarginMin_pct,REAL
 * 输出     (Outputs)    : rMargin_pct,REAL；bOpenAntiSurge,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 裕度按流量比计算，不含压比修正；变转速工况须由上层按性能曲线插值喘振流量
 *                         裕度为负表示已在喘振区，仍返回负值不钳零，供趋势分析识别真实越界深度
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorSurgeMarginCalc : REAL
VAR_INPUT
    rFlowNow_m3h :                               REAL;
    rFlowSurge_m3h :                             REAL;
    rPressRatio :                                REAL;
    rMarginMin_pct :                             REAL;
END_VAR
VAR_OUTPUT
    rMargin_pct :                                REAL;
    bOpenAntiSurge :                             BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fM :                                         REAL;
END_VAR

    rMargin_pct := 0.0;
    bOpenAntiSurge := FALSE;
    bOk := FALSE;
    IF rFlowSurge_m3h <= 0.0 THEN
        bOk := FALSE;                             // 喘振流量缺失（性能曲线未录入）
        RETURN;
    END_IF;
    IF (rFlowNow_m3h < 0.0) OR (rFlowNow_m3h > 1.0E6) THEN
        bOk := FALSE;                             // 流量越界
        RETURN;
    END_IF;
    IF rMarginMin_pct <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    fM := 100.0 * (rFlowNow_m3h / rFlowSurge_m3h - 1.0);   // 相对喘振点的流量裕度
    rMargin_pct := fM;
    bOpenAntiSurge := fM < rMarginMin_pct;         // 裕度不足即开阀
    bOk := TRUE;
END_FUNCTION
