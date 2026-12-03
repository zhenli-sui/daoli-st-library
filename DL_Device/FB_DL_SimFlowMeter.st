(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimFlowMeter
 * 类型 (Type)           : FB（流量计仿真：脉冲累积 + 小流量切除 + 反向流）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 模拟脉冲输出型流量计（涡轮/椭圆齿轮）：按瞬时流量与
 *                         仪表系数累积脉冲，整数脉冲对外输出，尾数留在内部——
 *                         这是"脉冲丢了"最容易被写错的地方（每周期取整丢弃尾数，
 *                         小流量时永远累计不起来）。并实现小流量切除与反向流。
 *                         现场价值：加药、配比计量靠累计量结算，尾数丢失会让
 *                         累计值系统性偏小，且小流量时直接为 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 4064（水表计量：
 *                         仪表系数 K、最小流量 Q1 与分界流量 Q2）与 OIML R117
 *                         （动态计量系统）的术语与判据独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 脉冲当量 = 1/K（L/脉冲）；切除阈值以下计为 0 但保留
 *                         尾数（不清零），避免切除边界反复丢累计；反向流按负
 *                         脉冲累计并置 bReverse，累计量不取绝对值。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFlowLpm   : REAL ｜ 真实瞬时流量（L/min，负值=反向）
// [IN   ] rKFactor   : REAL ｜ 仪表系数（脉冲/L），须 >0
// [IN   ] rCutoffLpm : REAL ｜ 小流量切除阈值（L/min），低于此值计 0
// [IN   ] rDtS       : REAL ｜ 调用周期（s）
// [IN   ] bReset     : BOOL｜ TRUE 时清零累计
// [OUT  ] diPulses   : DINT ｜ 本周期输出的整数脉冲数
// [OUT  ] rTotalL    : REAL ｜ 累计体积（L）
// [OUT  ] rRateLpm   : REAL ｜ 显示用瞬时流量（已切除，L/min）
// [OUT  ] bReverse   : BOOL ｜ 反向流
// [OUT  ] bValid     : BOOL ｜ K 系数合法
// 调用示例 / usage: fbFm(rFlowLpm := 12.0, rKFactor := 180.0, rCutoffLpm := 0.5,
//   rDtS := 0.1, bReset := FALSE, diPulses => diP, rTotalL => rTot,
//   rRateLpm => rRate, bReverse => bRev, bValid => bOk);
// 扫描周期 / scan:   状态保持型；按 100ms 调用。周期必须恒定：脉冲累积是积分量，
//                     周期抖动直接变成计量误差
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimFlowMeter
VAR_INPUT
    rFlowLpm   : REAL;
    rKFactor   : REAL;
    rCutoffLpm : REAL;
    rDtS       : REAL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    diPulses : DINT;
    rTotalL  : REAL;
    rRateLpm : REAL;
    bReverse : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    rAccPulse : REAL;
    rFlowEff  : REAL;
    rVolL     : REAL;
    nOut      : DINT;
END_VAR

diPulses := 0;
rRateLpm := 0.0;
bReverse := FALSE;
bValid := FALSE;

IF bReset THEN
    rAccPulse := 0.0;
    rTotalL := 0.0;
END_IF

IF (rKFactor > 0.0) AND (rDtS > 0.0) THEN
    bValid := TRUE;

    (* 1) 小流量切除：按绝对值判，反向小流量同样切除 *)
    IF ABS(rFlowLpm) < rCutoffLpm THEN
        rFlowEff := 0.0;
    ELSE
        rFlowEff := rFlowLpm;
    END_IF
    rRateLpm := rFlowEff;
    bReverse := (rFlowEff < 0.0);

    (* 2) 体积积分 + 脉冲累积（尾数留在 rAccPulse，不清零） *)
    rVolL := rFlowEff / 60.0 * rDtS;
    rTotalL := rTotalL + rVolL;
    rAccPulse := rAccPulse + rVolL * rKFactor;

    (* 3) 只把整数部分对外输出，避免"每周期取整丢尾数" *)
    IF rAccPulse >= 0.0 THEN
        nOut := REAL_TO_DINT(TRUNC(rAccPulse));
    ELSE
        nOut := -REAL_TO_DINT(TRUNC(ABS(rAccPulse)));
    END_IF
    diPulses := nOut;
    rAccPulse := rAccPulse - DINT_TO_REAL(nOut);
ELSE
    bValid := FALSE;
    diPulses := 0;
END_IF
END_FUNCTION_BLOCK
