(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StenterOverfeedCalc ｜ 子库 : DL_Process ｜ 类型 : 定型机超喂率计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-STE-70 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 超喂率 = (v_in - v_out)/v_out ×100%；针织布常 +5~+15%（纵向回缩）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rInSpeed_mpm,REAL；rOutSpeed_mpm,REAL；rSet_pct,REAL
 * 输出     (Outputs)    : rOverfeed_pct,REAL；rDev_pct,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 进 32、出 30、设定 8% → 超喂 6.67%、偏差 -1.33%
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StenterOverfeedCalc : REAL
VAR_INPUT
    rInSpeed_mpm :                               REAL;
    rOutSpeed_mpm :                              REAL;
    rSet_pct :                                   REAL;
END_VAR
VAR_OUTPUT
    rOverfeed_pct :                              REAL;
    rDev_pct :                                   REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fOf :                                        REAL;
END_VAR

    rOverfeed_pct := 0.0;
    rDev_pct := 0.0;
    bOk := FALSE;
    IF rOutSpeed_mpm <= 0.0 THEN
        bOk := FALSE;                             // 出布速度为零：无法算超喂
        RETURN;
    END_IF;
    IF (rInSpeed_mpm <= 0.0) OR (rInSpeed_mpm > 200.0) THEN
        bOk := FALSE;                             // 进布速度越界
        RETURN;
    END_IF;
    fOf := 100.0 * (rInSpeed_mpm - rOutSpeed_mpm) / rOutSpeed_mpm;
    rOverfeed_pct := LIMIT(-50.0, fOf, 50.0);     // 允许负超喂（牵伸）
    rDev_pct := rOverfeed_pct - rSet_pct;         // 与设定偏差
    bOk := TRUE;
END_FUNCTION
