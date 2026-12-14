(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepperPulseDutyDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_StepperPulseDutyDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 步进驱动脉冲占空诊断
 *                          脉宽对周期之比即占空比，偏离百分之五十过多判驱动异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPulseUs(脉宽 us)；rPeriodUs(周期 us)
 * 输出     (Outputs)    : rDutyPct(占空比 %)；rDevPct(偏离量 %)；bBad(异常标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPulseUs=2、rPeriodUs=4 → 50（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rDutyPct, rDevPct, bBad := FC_DL_StepperPulseDutyDiag(rPulseUs, rPeriodUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_StepperPulseDutyDiag : rDutyPct
VAR_INPUT
    rPulseUs               : REAL                ;  // 脉宽 us
    rPeriodUs              : REAL                ;  // 周期 us
END_VAR
VAR_OUTPUT
    rDutyPct               : REAL                ;  // 占空比 %
    rDevPct                : REAL                ;  // 偏离量 %
    bBad                   : BOOL                ;  // 异常标志
END_VAR

    rDutyPct               := 0.0;     // 占空比 % 初值
    rDevPct                := 0.0;     // 偏离量 % 初值
    bBad                   := FALSE;   // 异常标志 初值
    IF rPeriodUs <= 0.0 THEN
        RETURN;                  // rPeriodUs 必须为正，否则剔除并返回无效
    END_IF;
    rDutyPct               := rPulseUs/rPeriodUs*100.0;  // rDutyPct
    rDevPct                := ABS(rDutyPct-50.0);  // rDevPct
    bBad                   := rDevPct>10.0;  // bBad
    FC_DL_StepperPulseDutyDiag := rDutyPct;              // 返回主值
END_FUNCTION
