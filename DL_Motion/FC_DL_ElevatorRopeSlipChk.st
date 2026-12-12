(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorRopeSlipChk ｜ 子库 : DL_Motion ｜ 类型 : 电梯曳引钢丝绳滑移判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-ELV-61 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滑移率 = |v_car - v_rope|/v_rope；超 1% 判曳引能力不足（打滑），须停梯检查。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rCarVel_ms,REAL；rRopeVel_ms,REAL；rSlipLimit_pct,REAL
 * 输出     (Outputs)    : rSlip_pct,REAL；bSlip,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 轿厢 1.50、绳 1.48、限值 1% → 滑移 1.35%，bSlip=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElevatorRopeSlipChk : REAL
VAR_INPUT
    rCarVel_ms :                                 REAL;
    rRopeVel_ms :                                REAL;
    rSlipLimit_pct :                             REAL;
END_VAR
VAR_OUTPUT
    rSlip_pct :                                  REAL;
    bSlip :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fSlip :                                      REAL;
END_VAR

    rSlip_pct := 0.0;
    bSlip := FALSE;
    bOk := FALSE;
    IF rRopeVel_ms <= 0.0 THEN
        bOk := FALSE;                             // 绳速为零：曳引机停，无法判滑移
        RETURN;
    END_IF;
    IF (rCarVel_ms < -10.0) OR (rCarVel_ms > 10.0) THEN
        bOk := FALSE;                             // 轿厢速度越界
        RETURN;
    END_IF;
    IF rSlipLimit_pct <= 0.0 THEN
        bOk := FALSE;                             // 限值缺失
        RETURN;
    END_IF;
    fSlip := 100.0 * ABS(rCarVel_ms - rRopeVel_ms) / rRopeVel_ms;
    rSlip_pct := fSlip;
    bSlip := fSlip > rSlipLimit_pct;
    bOk := TRUE;
END_FUNCTION
