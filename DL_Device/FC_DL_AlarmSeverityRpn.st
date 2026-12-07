(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmSeverityRpn
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   报警定级 RPN：把 FMEA 的三个维度——严重度 S、发生频度 O、可探测性 D——
 *   合成风险序数，并给出等级与"是否必须先过安全检查"的结论。
 *   RPN = S × O × D（1..10 三维，最大 1000）。工程上分档：
 *     ≥200 → 立即处理（现场常配 P1）；100~199 → 计划处理（P2）；
 *     40~99 → 观察（P3）；<40 → 记录（P4）。
 *   可探测性 D 的口径必须写清：D=10 表示**几乎没有前置探测手段**（最危险），
 *   D=1 表示在线连续监测且立即报警。现场最常见的错误是把 D 当成"探测概率"，
 *   于是把 10 读成"很安全"，等级整体颠倒——本件在头注里把方向钉死。
 *   安全相关（S≥9 且 D≥7）不按 RPN 排队，直接要求独立安全功能复核。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60812:2018（FMEA 风险优先数）
 *                         第 6 章、ISO 12100 风险评估与风险减少流程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 三维均为整数 1..10，越界**不钳位**而返回 bValid=FALSE，
 *                         因为钳位会把"填错表"变成"看起来合理"的等级。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nS : INT ｜ 严重度 1..10（10 = 人身伤亡/重大合规事故）
// [IN ] nO : INT ｜ 发生频度 1..10（10 = 几乎持续发生）
// [IN ] nD : INT ｜ 可探测性 1..10（10 = 无前置探测，最难发现）
// [OUT] nRpn     : INT  ｜ 风险优先数 1..1000
// [OUT] nClass   : INT  ｜ 1=立即 2=计划 3=观察 4=记录
// [OUT] bSafety  : BOOL ｜ 需独立安全功能复核（S≥9 且 D≥7）
// [OUT] bValid   : BOOL ｜ 三维均在 1..10
// [RET] RPN      : INT（非法输入返回 -1）
// 计算口径 / formula: rpn = nS × nO × nD
// 调用示例 / usage:
//   nR := FC_DL_AlarmSeverityRpn(nS := 9, nO := 4, nD := 8, nRpn => nRp,
//           nClass => nC, bSafety => bS, bValid => bV);
//   // 9×4×8 = 288 → 立即处理；S=9 且 D=8 → bSafety=TRUE
//   // 6×3×2 = 36 → 记录级（有在线监测，后果中等）
// 扫描周期 / scan:  报警组态审核时批量调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmSeverityRpn : INT
VAR_INPUT
    nS : INT;
    nO : INT;
    nD : INT;
END_VAR
VAR_OUTPUT
    nRpn    : INT;
    nClass  : INT;
    bSafety : BOOL;
    bValid  : BOOL;
END_VAR

nRpn := 0; nClass := 4; bSafety := FALSE; bValid := FALSE;

// 段 1｜范围校验：任一维越界即整条作废（不做钳位，防止错表被"修正"成合理值）
IF (nS < 1) OR (nS > 10) THEN
    FC_DL_AlarmSeverityRpn := -1;
    RETURN;
END_IF;
IF (nO < 1) OR (nO > 10) THEN
    FC_DL_AlarmSeverityRpn := -1;
    RETURN;
END_IF;
IF (nD < 1) OR (nD > 10) THEN
    FC_DL_AlarmSeverityRpn := -1;
    RETURN;
END_IF;
bValid := TRUE;

// 段 2｜乘积（最大 1000，INT 足够；不转 LREAL，避免不同平台浮点差异）
nRpn := nS * nO * nD;

// 段 3｜安全优先级：严重度与不可探测性同时高的组合，不参与普通排队
IF (nS >= 9) AND (nD >= 7) THEN
    bSafety := TRUE;
END_IF;

// 段 4｜分档
IF nRpn >= 200 THEN
    nClass := 1;
ELSIF nRpn >= 100 THEN
    nClass := 2;
ELSIF nRpn >= 40 THEN
    nClass := 3;
ELSE
    nClass := 4;
END_IF;

FC_DL_AlarmSeverityRpn := nRpn;
END_FUNCTION
