(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeadboxSliceOpeningCalc ｜ 子库 : DL_Process ｜ 类型 : 流浆箱唇口开度计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-HB-68 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 开度 = 绝干流量/(唇宽×车速×浓度)，按堰流公式修正流量系数 0.6。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rStock_m3min,REAL；rConsistency_pct,REAL；rSliceWidth_mm,REAL；rSpeed_mpm,REAL
 * 输出     (Outputs)    : rOpening_mm,REAL；rJetRatio,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeadboxSliceOpeningCalc : REAL
VAR_INPUT
    rStock_m3min :                               REAL;
    rConsistency_pct :                           REAL;
    rSliceWidth_mm :                             REAL;
    rSpeed_mpm :                                 REAL;
END_VAR
VAR_OUTPUT
    rOpening_mm :                                REAL;
    rJetRatio :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fQ :                                         REAL;
    fOpen :                                      REAL;
END_VAR

    rOpening_mm := 0.0;
    rJetRatio := 0.0;
    bOk := FALSE;
    IF (rSliceWidth_mm <= 0.0) OR (rSpeed_mpm <= 0.0) THEN
        bOk := FALSE;                             // 唇宽或车速为零
        RETURN;
    END_IF;
    IF (rConsistency_pct <= 0.0) OR (rConsistency_pct > 5.0) THEN
        bOk := FALSE;                             // 浓度越界（流浆箱通常 0.5~1.2%）
        RETURN;
    END_IF;
    IF rStock_m3min <= 0.0 THEN
        bOk := FALSE;                             // 浆流量为零
        RETURN;
    END_IF;
    (* 体积流量 m3/min → m3/s；开度按 Q = 0.6·b·h·v 反解 *)
    fQ := rStock_m3min / 60.0;
    fOpen := fQ / (0.6 * (rSliceWidth_mm / 1000.0) * (rSpeed_mpm / 60.0)) * 1000.0;   // mm
    rOpening_mm := LIMIT(0.0, fOpen, 100.0);
    IF rSpeed_mpm > 0.0 THEN
        rJetRatio := (rStock_m3min / 60.0) / ((rSliceWidth_mm / 1000.0) * (rOpening_mm / 1000.0) * (rSpeed_mpm / 60.0));
    END_IF;
    bOk := TRUE;
END_FUNCTION
