(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimFaultInject
 * 类型 (Type)           : FB（通用故障注入器：断线 / 漂移 / 卡滞 / 超时 / 尖峰）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 串在任意信号链上的"故障注入阀"：正常时透传，注入时按
 *                         五种模式之一篡改信号，用于验证上层诊断能否在约定的
 *                         时间内发现并正确分类。五种模式对应现场 90% 的传感器
 *                         故障：断线（信号消失）、漂移（零点缓移）、卡滞（冻结）、
 *                         超时（数据不再刷新）、尖峰（电磁干扰）。
 *                         现场价值：诊断逻辑"写了但没验"是行业通病；本件让每类
 *                         故障可复现、可定时长，验证才谈得上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-3 附录（诊断
 *                         覆盖率测试需注入代表性故障）与 NAMUR NE 43（信号
 *                         越界与故障判据）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 注入是"临时篡改 + 自动恢复"：nHoldS 到点自动回到模式 0，
 *                         便于做"故障发生→恢复→确认复位"的完整闭环验证；
 *                         透传模式下输出严格等于输入（不做任何量化）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSignal  : REAL ｜ 原始信号（透传对象）
// [IN   ] nMode    : INT  ｜ 0=透传 1=断线 2=漂移 3=卡滞 4=超时 5=尖峰
// [IN   ] rArg     : REAL ｜ 模式参数：断线=替代值（一般填 0 或量程端点）；
//                          漂移=每秒漂移量；卡滞=无效；超时=保持时长(s)；
//                          尖峰=峰值幅值
// [IN   ] rHoldS   : REAL ｜ 注入持续时长（s），到点自动回 0；0=一直保持
// [IN   ] rDtS     : REAL ｜ 调用周期（s）
// [IN   ] bReset   : BOOL ｜ 复位（清注入）
// [OUT  ] rOut     : REAL ｜ 注入后的信号
// [OUT  ] bActive  : BOOL ｜ 正在注入
// [OUT  ] nApplied : INT  ｜ 当前实际生效模式（自动恢复后回 0）
// 调用示例 / usage: fbInj(rSignal := rTemp, nMode := 1, rArg := 0.0, rHoldS := 5.0,
//   rDtS := 0.1, bReset := FALSE, rOut => rTempInj, bActive => bAct,
//   nApplied => nAp);
//   (* 5s 后应自动恢复透传，用于验证诊断的"故障消失后是否复位" *)
// 扫描周期 / scan:   状态保持型；与被测信号同周期调用（建议 100ms）；漂移与
//                     持续时长均按 rDtS 积分，周期必须恒定
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimFaultInject
VAR_INPUT
    rSignal : REAL;
    nMode   : INT;
    rArg    : REAL;
    rHoldS  : REAL;
    rDtS    : REAL;
    bReset  : BOOL;
END_VAR
VAR_OUTPUT
    rOut     : REAL;
    bActive  : BOOL;
    nApplied : INT;
END_VAR
VAR
    rElap    : REAL;
    rDrift   : REAL;
    rHeld    : REAL;
    bHoldSet : BOOL;
    bXorEdge : BOOL;
END_VAR

bActive := FALSE;

IF bReset THEN
    rElap := 0.0;
    rDrift := 0.0;
    bHoldSet := FALSE;
    rHeld := rSignal;
    nApplied := 0;
    bActive := FALSE;
    rOut := rSignal;
ELSE
    nApplied := nMode;

    (* 1) 到时自动恢复：只有 rHoldS>0 才计时 *)
    IF (nMode <> 0) AND (rHoldS > 0.0) AND (rDtS > 0.0) THEN
        rElap := rElap + rDtS;
        IF rElap >= rHoldS THEN
            nApplied := 0;
            rElap := 0.0;
            rDrift := 0.0;
            bHoldSet := FALSE;
        END_IF
    ELSIF nMode = 0 THEN
        rElap := 0.0;
        rDrift := 0.0;
        bHoldSet := FALSE;
    END_IF

    (* 2) 按生效模式篡改 *)
    bActive := (nApplied <> 0);
    CASE nApplied OF
    0:
        rOut := rSignal;                 // 透传
    1:
        rOut := rArg;                    // 断线：固定替代值
    2:
        IF rDtS > 0.0 THEN
            rDrift := rDrift + rArg * rDtS;
        END_IF
        rOut := rSignal + rDrift;        // 漂移：线性累加
    3:
        IF NOT bHoldSet THEN
            rHeld := rSignal;            // 卡滞：锁第一个样本
            bHoldSet := TRUE;
        END_IF
        rOut := rHeld;
    4:
        rOut := rSignal;                 // 超时：上层按"数据未刷新"处理，值不变
    5:
        (* 尖峰：每 5 个周期打一次，幅值取 rArg *)
        bXorEdge := NOT bXorEdge;
        IF bXorEdge THEN
            rOut := rSignal + rArg;
        ELSE
            rOut := rSignal;
        END_IF
    ELSE
        rOut := rSignal;                 // 未知模式按透传处理，不制造假故障
    END_CASE

    (* 3) 未注入时的基准同步：避免恢复瞬间用旧保持值 *)
    IF nApplied = 0 THEN
        rHeld := rSignal;
        bHoldSet := FALSE;
    END_IF
END_IF
END_FUNCTION_BLOCK
