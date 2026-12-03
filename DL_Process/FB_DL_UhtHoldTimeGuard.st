(*==============================================================================
 * 组件名称 (Component)  : FB_DL_UhtHoldTimeGuard
 * 类型 (Type)           : FB（食品饮料：UHT 保温管停留时间保障与回流联锁）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料杀菌
 * 功能 (Function)       : UHT 的杀菌效果取决于"在保温管里待了多久"，而停留时间
 *                         由管容积除以流量决定：流量一冲高，停留时间立刻变短，
 *                         温度再高也补不回来。本件按 t = V/Q 实时算停留时间，
 *                         低于下限即请求回流阀动作（产品回缓冲罐，不进入无菌段），
 *                         并锁存到人工复位——回流是产品损失，不允许自动反复切换。
 *                         同时输出余量秒数与流量上限，便于运行人员知道"还能开多大"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 UHT 超高温瞬时灭菌
 *                         （保温管停留时间 = 容积/流量）工艺原理与无菌段回流
 *                         联锁惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 流量为 0 时停留时间视为无穷大（不触发回流），
 *                         但 bNoFlow 置位以便区分"停机"与"正常运行"。
 *                         bDivert 一旦置位需 bReset 才清除（锁存）。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能监视
// [IN   ] rFlowLph     : REAL ｜ 产品流量（L/h）
// [IN   ] rHoldVolL    : REAL ｜ 保温管有效容积（L）
// [IN   ] rMinHoldS    : REAL ｜ 最小允许停留时间（s，如 4.0）
// [IN   ] rFlowMaxLph  : REAL ｜ 工艺允许最大流量（L/h）
// [IN   ] bReset       : BOOL ｜ 复位锁存
// [OUT  ] rHoldS       : REAL ｜ 当前停留时间（s）
// [OUT  ] rMarginS     : REAL ｜ 余量（s，可为负）
// [OUT  ] rFlowLimitLph : REAL｜ 满足最小停留时间所允许的最大流量（L/h）
// [OUT  ] bDivert      : BOOL ｜ 请求回流（锁存）
// [OUT  ] bNoFlow      : BOOL ｜ 无流量（停机/待料）
// [OUT  ] nDivertCount : DINT ｜ 回流请求累计
// 调用示例 / usage:
//   fbUht(bEnable := TRUE, rFlowLph := rFlow, rHoldVolL := 18.5,
//         rMinHoldS := 4.0, rFlowMaxLph := 20000.0, bReset := bAck);
//   bDivertValve := fbUht.bDivert;
// 扫描周期 / scan:   每周期调用（建议 ≤100 ms，回流判断对流量突变要快）
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 除法含零分母保护，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_UhtHoldTimeGuard
VAR_INPUT
    bEnable     : BOOL;
    rFlowLph    : REAL;
    rHoldVolL   : REAL := 18.5;
    rMinHoldS   : REAL := 4.0;
    rFlowMaxLph : REAL := 20000.0;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    rHoldS        : REAL;
    rMarginS      : REAL;
    rFlowLimitLph : REAL;
    bDivert       : BOOL;
    bNoFlow       : BOOL;
    nDivertCount  : DINT;
END_VAR
VAR
    rQ : REAL;
    bPrevDivert : BOOL;
END_VAR

rHoldS := 0.0;
rMarginS := 0.0;
rFlowLimitLph := 0.0;
bNoFlow := FALSE;

IF bReset THEN
    bDivert := FALSE;
END_IF

IF (NOT bEnable) OR (rHoldVolL <= 0.0) OR (rMinHoldS <= 0.0) THEN
    RETURN;
END_IF

// 满足最小停留时间的流量上限：Q_max = V / t_min × 3600
rFlowLimitLph := rHoldVolL / rMinHoldS * 3600.0;
IF (rFlowMaxLph > 0.0) AND (rFlowLimitLph > rFlowMaxLph) THEN
    rFlowLimitLph := rFlowMaxLph;
END_IF

rQ := rFlowLph;
IF rQ <= 0.0 THEN
    bNoFlow := TRUE;
    rHoldS := 0.0;
    rMarginS := 0.0;
    RETURN;                                   // 停机不算欠时
END_IF

rHoldS := rHoldVolL / rQ * 3600.0;
rMarginS := rHoldS - rMinHoldS;

IF rHoldS < rMinHoldS THEN
    bDivert := TRUE;
    IF NOT bPrevDivert THEN
        nDivertCount := nDivertCount + 1;
    END_IF
END_IF

bPrevDivert := bDivert;

END_FUNCTION_BLOCK
