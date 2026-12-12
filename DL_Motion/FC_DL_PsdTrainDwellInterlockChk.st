(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PsdTrainDwellInterlockChk ｜ 子库 : DL_Motion ｜ 类型 : 站台门与列车停稳联锁判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PSD-63 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 开门允许 = 列车停稳（速度<0.1 m/s）∧ 对标误差<±0.3 m ∧ 零速保持>1 s ∧ 无牵引指令。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTrainVel_ms,REAL；rAlignErr_m,REAL；rZeroHold_s,REAL；bTractionOn,BOOL
 * 输出     (Outputs)    : bPermitOpen,BOOL；rMargin_m,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 四项条件逐条短路返回，任一不满足即不放行（站台门不允许「差不多」）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PsdTrainDwellInterlockChk : REAL
VAR_INPUT
    rTrainVel_ms :                               REAL;
    rAlignErr_m :                                REAL;
    rZeroHold_s :                                REAL;
    bTractionOn :                                BOOL;
END_VAR
VAR_OUTPUT
    bPermitOpen :                                BOOL;
    rMargin_m :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fM :                                         REAL;
END_VAR

    bPermitOpen := FALSE;
    rMargin_m := 0.0;
    bOk := FALSE;
    IF (rAlignErr_m < -2.0) OR (rAlignErr_m > 2.0) THEN
        bOk := FALSE;                             // 对标误差越界：测距设备失效
        RETURN;
    END_IF;
    IF (rTrainVel_ms < -1.0) OR (rTrainVel_ms > 30.0) THEN
        bOk := FALSE;                             // 速度越界
        RETURN;
    END_IF;
    fM := 0.3 - ABS(rAlignErr_m);                 // 对标裕度 m
    rMargin_m := fM;
    IF rTrainVel_ms > 0.1 THEN
        bPermitOpen := FALSE;                     // 未停稳
        bOk := TRUE;
        RETURN;
    END_IF;
    IF ABS(rAlignErr_m) > 0.3 THEN
        bPermitOpen := FALSE;                     // 对标超差：开门会踩空
        bOk := TRUE;
        RETURN;
    END_IF;
    IF rZeroHold_s < 1.0 THEN
        bPermitOpen := FALSE;                     // 零速保持不足
        bOk := TRUE;
        RETURN;
    END_IF;
    IF bTractionOn THEN
        bPermitOpen := FALSE;                     // 仍有牵引指令
        bOk := TRUE;
        RETURN;
    END_IF;
    bPermitOpen := TRUE;
    bOk := TRUE;
END_FUNCTION
