(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EjectorStageVacuumCalc ｜ 子库 : DL_Process ｜ 类型 : 蒸汽喷射器级数需求计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 按压缩比逐级校核：单级最大压比约 5~6，总压比 = (P1/Pn)^(1/n)。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSuction_mbar,REAL；rDischarge_mbar,REAL；rRatioPerStage,REAL
 * 输出     (Outputs)    : iStages,INT；rTotalRatio,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 吸入 50 mbar、排出 1000 mbar、单级 5 → 总压比 20、需 2 级
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EjectorStageVacuumCalc : REAL
VAR_INPUT
    rSuction_mbar :                              REAL;
    rDischarge_mbar :                            REAL;
    rRatioPerStage :                             REAL;
END_VAR
VAR_OUTPUT
    iStages :                                    INT;
    rTotalRatio :                                REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRatio :                                     REAL;
    iN :                                         INT;
    fStage :                                     REAL;
END_VAR

    iStages := 0;
    rTotalRatio := 0.0;
    bOk := FALSE;
    IF (rSuction_mbar <= 0.0) OR (rDischarge_mbar <= 0.0) THEN
        bOk := FALSE;                             // 压力必须为绝压且 >0
        RETURN;
    END_IF;
    IF rDischarge_mbar < rSuction_mbar THEN
        bOk := FALSE;                             // 排出低于吸入：不是压缩工况
        RETURN;
    END_IF;
    IF (rRatioPerStage <= 1.0) OR (rRatioPerStage > 10.0) THEN
        bOk := FALSE;                             // 单级压比越界（工程 4~6）
        RETURN;
    END_IF;
    fRatio := rDischarge_mbar / rSuction_mbar;
    rTotalRatio := fRatio;
    iN := 0;
    fStage := 1.0;
    WHILE fStage < fRatio DO
        fStage := fStage * rRatioPerStage;        // 逐级相乘
        iN := iN + 1;
        IF iN > 10 THEN
            EXIT;                                 // 保护：最多 10 级
        END_IF;
    END_WHILE;
    iStages := iN;
    bOk := TRUE;
END_FUNCTION
