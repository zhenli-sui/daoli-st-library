(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BessOcvSocCorrect
 * 类型 (Type)           : FB（储能：静置 OCV 修正 SOC，带静置门与窗口校验）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 安时积分算 SOC 会累积漂移（电流零漂、效率误差），电池行业
 *                         的标准做法是"静置后用开路电压反查 SOC 校准"。但静置条件
 *                         极易被忽略：只要还有电流，端电压就含内阻压降，此刻校准
 *                         就是拿错误的电压去改正确的 SOC，越校越偏。本件把三道门
 *                         做硬：① 电流绝对值持续低于阈值达 tRestNeed 才算静置
 *                         （计时中断即清零，不允许"累计够时长"）；② OCV 反查值
 *                         与当前估计差值必须在 rMaxCorrPct 窗口内，超窗说明 OCV
 *                         曲线或温度补偿不匹配，拒绝修正并置位；③ 修正按增益
 *                         缓步进行，不一次性覆盖，避免 SOC 跳变影响调度。
 *                         现场价值：SOC 长期不漂，且校不准时能明确报"校不了"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 SOC 定义与
 *                         开路电压法（OCV-SOC）校准实践、GB/T 34131 SOC 误差
 *                         要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : OCV 反查用线性两点近似（rOcvEmpty/rOcvFull 对应 0%/100%），
 *                         精度不如查表，用于"纠漂移"足够；若现场有 OCV 表，应由
 *                         上层算出 rSocOcv 后改用覆盖模式（直接把 rSocOut 接表值）。
 *                         tRestNeed 建议 1800s（30min）；rGain 建议 0.2~0.5。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable     : BOOL ｜ 修正使能
// [IN   ] rCurrentA   : REAL ｜ 簇电流（A，充电为正）
// [IN   ] rVoltAvg    : REAL ｜ 平均单体电压（V）
// [IN   ] rSocEst     : REAL ｜ 安时积分得到的 SOC（%）
// [IN   ] rCurThreshA : REAL ｜ 静置电流阈值（A），建议 2.0
// [IN   ] tRestNeed   : TIME ｜ 需要的静置时长，建议 T#30M
// [IN   ] rOcvEmpty   : REAL ｜ 0% SOC 对应单体电压（V），建议 2.80（磷酸铁锂 2.50）
// [IN   ] rOcvFull    : REAL ｜ 100% SOC 对应单体电压（V），建议 3.45（磷酸铁锂 3.65）
// [IN   ] rMaxCorrPct : REAL ｜ 允许修正的最大差值（百分点），建议 8.0
// [IN   ] rGain       : REAL ｜ 修正增益 0~1，建议 0.3
// [OUT  ] rSocOut     : REAL ｜ 修正后的 SOC（%）
// [OUT  ] rSocOcv     : REAL ｜ OCV 反查 SOC（%）
// [OUT  ] rDeltaPct   : REAL ｜ 本次修正量（百分点）
// [OUT  ] bResting    : BOOL ｜ 当前满足静置条件
// [OUT  ] bCorrected  : BOOL ｜ 本周期执行了修正
// [OUT  ] bWindowFail : BOOL ｜ 差值超窗，拒绝修正（需查 OCV 参数）
// [OUT  ] bValid      : BOOL ｜ 参数合法
// 调用示例 / usage: fbOcv(bEnable := TRUE, rCurrentA := rIPack, rVoltAvg := rVavg,
//     rSocEst := rSocAh, rCurThreshA := 2.0, tRestNeed := T#30M,
//     rOcvEmpty := 3.00, rOcvFull := 3.40, rMaxCorrPct := 8.0, rGain := 0.3);
//   IF fbOcv.bWindowFail THEN 报"SOC 与 OCV 严重不符，检查 OCV 参数" END_IF
//   修正后的 SOC：rSoc := fbOcv.rSocOut;
// 扫描周期 / scan:   有状态（TON 静置计时）；每周期调用，周期 500ms~1s
// 运行环境 / env:   IEC 61131-3 标准 ST；TON 为标准功能块，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BessOcvSocCorrect
VAR_INPUT
    bEnable     : BOOL;
    rCurrentA   : REAL;
    rVoltAvg    : REAL;
    rSocEst     : REAL;
    rCurThreshA : REAL;
    tRestNeed   : TIME;
    rOcvEmpty   : REAL;
    rOcvFull    : REAL;
    rMaxCorrPct : REAL;
    rGain       : REAL;
END_VAR
VAR_OUTPUT
    rSocOut     : REAL;
    rSocOcv     : REAL;
    rDeltaPct   : REAL;
    bResting    : BOOL;
    bCorrected  : BOOL;
    bWindowFail : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    tmRest : TON;
    bQuiet : BOOL;
    rSpan  : REAL;
    rDiff  : REAL;
END_VAR

bValid := (rOcvFull > rOcvEmpty) AND (rCurThreshA > 0.0) AND (rGain > 0.0)
          AND (rGain <= 1.0) AND (rMaxCorrPct > 0.0);

rSocOut := rSocEst;
rSocOcv := 0.0;
rDeltaPct := 0.0;
bCorrected := FALSE;
bWindowFail := FALSE;

IF NOT bValid THEN
    bResting := FALSE;
    tmRest(IN := FALSE, PT := tRestNeed);
    RETURN;
END_IF

(* 1) 静置计时：电流回到阈值以上立刻清零，不允许"累计够时长就校准" *)
bQuiet := ABS(rCurrentA) <= rCurThreshA;
tmRest(IN := bEnable AND bQuiet, PT := tRestNeed);
bResting := tmRest.Q;

(* 2) OCV → SOC 线性反查（0% 与 100% 两点） *)
rSpan := rOcvFull - rOcvEmpty;
IF rSpan > 0.0 THEN
    rSocOcv := (rVoltAvg - rOcvEmpty) / rSpan * 100.0;
    IF rSocOcv > 100.0 THEN
        rSocOcv := 100.0;
    END_IF
    IF rSocOcv < 0.0 THEN
        rSocOcv := 0.0;
    END_IF
END_IF

(* 3) 只有静置达成才允许修正；否则保持估计值不变 *)
IF bResting THEN
    rDiff := rSocOcv - rSocEst;
    IF ABS(rDiff) > rMaxCorrPct THEN
        (* 超窗：拒绝修正，宁可继续漂也不要错校 *)
        bWindowFail := TRUE;
        rSocOut := rSocEst;
    ELSE
        rDeltaPct := rGain * rDiff;
        rSocOut := rSocEst + rDeltaPct;
        IF rSocOut > 100.0 THEN
            rSocOut := 100.0;
        END_IF
        IF rSocOut < 0.0 THEN
            rSocOut := 0.0;
        END_IF
        bCorrected := ABS(rDeltaPct) > 0.01;
    END_IF
END_IF

END_FUNCTION_BLOCK
