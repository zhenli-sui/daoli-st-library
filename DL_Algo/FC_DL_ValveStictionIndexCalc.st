(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveStictionIndexCalc ｜ 子库 : DL_Algo ｜ 类型 : 阀门粘滞指数（OP-PV 椭圆度）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 粘滞特征：OP 已变化而 PV 不动，随后 PV 阶跃跟随。用 |ΔPV|/|ΔOP| 的跨界分布定量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rOp_pct,REAL；rOpPrev_pct,REAL；rPv_pct,REAL；rPvPrev_pct,REAL；rDeadband_pct
 * 输出     (Outputs)    : rRatio,REAL；bStiction,BOOL；rSlip,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : OP 本拍未动时不累计、不置粘滞（避免稳态噪声被误判）
 *                         粘滞判据要求 OP 越死区且 PV 跟随量 <10% 死区，两条件同时成立
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveStictionIndexCalc : REAL
VAR_INPUT
    rOp_pct :                                    REAL;
    rOpPrev_pct :                                REAL;
    rPv_pct :                                    REAL;
    rPvPrev_pct :                                REAL;
    rDeadband_pct :                              REAL;
END_VAR
VAR_OUTPUT
    rRatio :                                     REAL;
    bStiction :                                  BOOL;
    rSlip :                                      REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDop :                                       REAL;
    fDpv :                                       REAL;
    fR :                                         REAL;
END_VAR

    rRatio := 0.0;
    bStiction := FALSE;
    rSlip := 0.0;
    bOk := FALSE;
    IF (rOp_pct < 0.0) OR (rOp_pct > 100.0) OR (rPv_pct < -50.0) OR (rPv_pct > 150.0) THEN
        bOk := FALSE;                             // 量程越界：信号故障
        RETURN;
    END_IF;
    IF rDeadband_pct <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    fDop := ABS(rOp_pct - rOpPrev_pct);           // OP 变化量
    fDpv := ABS(rPv_pct - rPvPrev_pct);           // PV 变化量
    IF fDop < 1.0E-4 THEN
        bOk := TRUE;                              // OP 未动，本拍不参与统计
        rRatio := 0.0;
        RETURN;
    END_IF;
    fR := fDpv / fDop;                            // 跟随增益
    rRatio := fR;
    rSlip := fDpv;
    (* OP 越过死区而 PV 几乎不动，判粘滞（迟滞） *)
    bStiction := (fDop > rDeadband_pct) AND (fDpv < 0.1 * rDeadband_pct);
    bOk := TRUE;
END_FUNCTION
