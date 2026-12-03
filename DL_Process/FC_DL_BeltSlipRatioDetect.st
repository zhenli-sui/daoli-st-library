(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltSlipRatioDetect
 * 类型 (Type)           : FC（矿山：皮带打滑率判定，含启动期抑制）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿输送
 * 功能 (Function)       : 打滑 = 滚筒在转、皮带没跟上，滑差率 s =（v滚筒 − v皮带）/
 *                         v滚筒。满载上运的皮带滑差 1~3% 属正常（弹性伸长），
 *                         超过 5% 就在打滑，10 min 内能把皮带烧穿。难点在启动：
 *                         重载启动瞬间滑差可到 8%，若按稳态阈值判会一起步就跳闸。
 *                         本件按"启动后 nMaskMs 内用放宽阈值、之后用正常阈值"处理，
 *                         并要求持续 nConfirmCycles 次才判打滑，避免测速齿盘缺齿造成
 *                         的单点假值。滚筒测速为 0 时（停机）直接不判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据带式输送机滑差率定义、
 *                         重载启动滑差特性与打滑保护整定经验独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 速度单位任意但两者必须一致（m/s 推荐）。bStartupMask
 *                         为 TRUE 时使用 rMaskLimitPct。bSlip 为确认后的结论，
 *                         bSlipRaw 为即时判据。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPulleyMs    : REAL ｜ 滚筒线速度（m/s）
// [IN   ] rBeltMs      : REAL ｜ 皮带宽速度（m/s）
// [IN   ] rSlipLimitPct : REAL｜ 稳态滑差上限（%，通行 5.0）
// [IN   ] rMaskLimitPct : REAL｜ 启动期滑差上限（%，通行 10.0）
// [IN   ] bStartupMask : BOOL ｜ 处于启动抑制期
// [IN   ] nStreak      : INT  ｜ 当前连续超限次数（调用方持有）
// [IN   ] nConfirmCycles : INT｜ 确认次数
// [OUT  ] rSlipPct     : REAL ｜ 滑差率（%）
// [OUT  ] bSlipRaw     : BOOL ｜ 即时超限
// [OUT  ] bSlip        : BOOL ｜ 确认打滑
// [OUT  ] rLimitUsed   : REAL ｜ 本次采用的阈值（%）
// [OUT  ] bNoMotion    : BOOL ｜ 无运动（不判）
// 调用示例 / usage:
//   bSlip := FC_DL_BeltSlipRatioDetect(rPulleyMs := rVp, rBeltMs := rVb,
//       rSlipLimitPct := 5.0, rMaskLimitPct := 10.0, bStartupMask := bStart,
//       nStreak := nSk, nConfirmCycles := 3, rSlipPct => rS, bSlipRaw => rRaw,
//       bSlip => bS, rLimitUsed => rL, bNoMotion => bNM);
// 扫描周期 / scan:   每周期调用（建议 50~100 ms）；连限次数由调用方维护
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 除法含零分母保护，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BeltSlipRatioDetect : BOOL
VAR_INPUT
    rPulleyMs      : REAL;
    rBeltMs        : REAL;
    rSlipLimitPct  : REAL := 5.0;
    rMaskLimitPct  : REAL := 10.0;
    bStartupMask   : BOOL := FALSE;
    nStreak        : INT := 0;
    nConfirmCycles : INT := 1;
END_VAR
VAR_OUTPUT
    rSlipPct   : REAL;
    bSlipRaw   : BOOL;
    bSlip      : BOOL;
    rLimitUsed : REAL;
    bNoMotion  : BOOL;
END_VAR
VAR
    rLim : REAL;
    nN   : INT;
END_VAR

FC_DL_BeltSlipRatioDetect := FALSE;
rSlipPct := 0.0;
bSlipRaw := FALSE;
bSlip := FALSE;
bNoMotion := FALSE;

// 滚筒不转：停机或未启动，滑差无意义（此时皮带若在动才是异常，交由其它判据）
IF rPulleyMs <= 0.05 THEN
    bNoMotion := TRUE;
    rLimitUsed := 0.0;
    RETURN;
END_IF

rSlipPct := (rPulleyMs - rBeltMs) / rPulleyMs * 100.0;

// 皮带比滚筒快只会是测速标定错，按 0 处理不给负滑差
IF rSlipPct < 0.0 THEN
    rSlipPct := 0.0;
END_IF

IF bStartupMask THEN
    rLim := rMaskLimitPct;
ELSE
    rLim := rSlipLimitPct;
END_IF
rLimitUsed := rLim;

bSlipRaw := rSlipPct > rLim;

nN := nConfirmCycles;
IF nN < 1 THEN
    nN := 1;
END_IF
bSlip := bSlipRaw AND (nStreak >= nN);

FC_DL_BeltSlipRatioDetect := bSlip;

END_FUNCTION
