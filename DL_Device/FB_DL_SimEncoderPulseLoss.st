(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimEncoderPulseLoss
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·编码器非理想性
 * 功能 (Function)       :
 *   模拟增量编码器的"丢脉冲"：每 k 个脉冲丢 1 个，造成累计位置偏差。
 *   为什么丢脉冲比"计数抖动"更值得仿真：抖动是随机的、可被滤波平均掉；
 *   丢脉冲是**单向累积**的——只少不多，位置误差随时间线性增长，且方向永远一致。
 *   现场表现是"回原点越走越偏""定长剪切越切越短"，而在理想仿真里位置永远精确。
 *   模型：每 nKeep 个真实脉冲输出 nKeep−1 个（nKeep 由丢包率反算），
 *   用 DINT 计数器实现，不需要随机数，保证测试可复现；
 *   输出 fPosErrPct 为累计偏差占真实脉冲数的百分比，用于验证"是否触发再归零"。
 *   丢包率 0 时严格直通（不做任何取整），避免"设 0 也有误差"的假故障。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据增量编码器信号完整性
 *                         （IEC 60068-2-6 振动环境下的脉冲丢失）与计数累积误差分析
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 DINT/REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；输入为本周期新增脉冲数（增量），不是累计值
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable   : BOOL｜ FALSE 时直通
// [IN ] nPulses   : DINT ｜ 本周期真实新增脉冲数（0..100000）
// [IN ] fLossPct  : REAL ｜ 丢脉冲百分比 %（0..20，典型 0.1~2.0）
// [OUT] nOut      : DINT ｜ 实际输出脉冲数
// [OUT] nLost     : DINT ｜ 累计丢失脉冲数
// [OUT] fPosErrPct : REAL ｜ 累计位置偏差 %（相对累计真实脉冲）
// [OUT] bKeepAlive : BOOL｜ 输出仍在本周期有新脉冲（防"整段静止"误判）
// 计算口径 / formula: nKeep = round(100/fLossPct)；每 nKeep 个真实脉冲丢 1 个
// 调用示例 / usage:
//   fbE(bEnable := TRUE, nPulses := nInc, fLossPct := 1.0, nOut => nO,
//       nLost => nL, fPosErrPct => fE, bKeepAlive => bK);
//   // 1% 丢包 → 每 100 脉冲丢 1 个；累计 10000 脉冲后位置差 100 脉冲（1%）
// 扫描周期 / scan:  与高速计数任务同周期；有状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimEncoderPulseLoss
VAR_INPUT
    bEnable  : BOOL;
    nPulses  : DINT;
    fLossPct : REAL;
END_VAR
VAR_OUTPUT
    nOut      : DINT;
    nLost     : DINT;
    fPosErrPct : REAL;
    bKeepAlive : BOOL;
END_VAR
VAR
    nKeep    : DINT;
    nPhase   : DINT;
    nReal    : DINT;
    nTrueTot : DINT;
    nOutTot  : DINT;
    nInc     : DINT;
    i        : DINT;
    bInit    : BOOL;
END_VAR

IF NOT bInit THEN
    nPhase := 0;
    nLost := 0;
    nTrueTot := 0;
    nOutTot := 0;
    bInit := TRUE;
END_IF;

// 段 1｜直通（含丢包率为 0 的严格直通）
IF (NOT bEnable) OR (fLossPct <= 0.0) THEN
    nOut := nPulses;
    bKeepAlive := (nPulses > 0);
    IF nPulses > 0 THEN
        nTrueTot := nTrueTot + nPulses;
        nOutTot := nOutTot + nPulses;
        IF nTrueTot > 0 THEN
            fPosErrPct := ((DINT_TO_REAL(nOutTot) - DINT_TO_REAL(nTrueTot)) * 100.0)
                          / DINT_TO_REAL(nTrueTot);
        END_IF;
    END_IF;
    RETURN;
END_IF;

nInc := nPulses;
IF nInc < 0 THEN
    nInc := 0;                         // 反向脉冲不在此件处理（由下游按方向累加）
END_IF;

// 段 2｜由丢包率反算"每 nKeep 丢 1 个"：至少 2，最多 10000
IF fLossPct > 20.0 THEN
    fLossPct := 20.0;
END_IF;
nKeep := REAL_TO_DINT(100.0 / fLossPct + 0.5);
IF nKeep < 2 THEN
    nKeep := 2;
END_IF;
IF nKeep > 10000 THEN
    nKeep := 10000;
END_IF;

// 段 3｜逐个计数丢脉冲：不用批量取模，避免"整周期全丢"的失真
nOut := 0;
nReal := nInc;
FOR i := 1 TO 100000 DO
    IF nReal <= 0 THEN
        EXIT;
    END_IF;
    nPhase := nPhase + 1;
    IF nPhase >= nKeep THEN
        nPhase := 0;
        nLost := nLost + 1;            // 该脉冲被丢
    ELSE
        nOut := nOut + 1;
    END_IF;
    nReal := nReal - 1;
END_FOR;

// 段 4｜累计统计
nTrueTot := nTrueTot + nInc;
nOutTot := nOutTot + nOut;
IF nTrueTot > 0 THEN
    fPosErrPct := ((DINT_TO_REAL(nOutTot) - DINT_TO_REAL(nTrueTot)) * 100.0)
                  / DINT_TO_REAL(nTrueTot);
ELSE
    fPosErrPct := 0.0;
END_IF;
bKeepAlive := (nOut > 0);
END_FUNCTION_BLOCK
