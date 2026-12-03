(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindYawBrakeWearCalc
 * 类型 (Type)           : FC（风电：偏航制动磨损与剩余寿命）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 偏航制动器的磨损量与"累计滑移角度 × 制动压力"成正比，
 *                         而不是与动作次数成正比：一次大风下的持续滑移，磨损
 *                         可能超过百次小幅对风动作。按次数做维保计划是常见
 *                         错误。本件按带符号累计偏航角与平均制动压力折算磨损
 *                         增量，累加到历史值，输出剩余寿命百分比与更换建议。
 *                         现场价值：把偏航刹车片从"按年更换"变成按实测磨损更换，
 *                         同时能解释"为什么这台的刹车片磨得快"（滑移多）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据摩擦磨损（磨损量 ∝ 滑移
 *                         距离 × 正压力）与偏航制动器维保手册通用方法独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 角度 °（累计绝对值）；压力 bar（相对额定压力的比值
 *                         由 rPressRated 给出）；磨损率 µm/(°·额定压力)。
 *                         剩余寿命 = (极限 − 累计)/极限 × 100%，下限截 0。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rYawTravelDeg : REAL ｜ 本周期偏航滑移角度（°，取绝对值）
// [IN   ] rPressBar    : REAL ｜ 制动压力（bar）
// [IN   ] rPressRated  : REAL ｜ 额定制动压力（bar）
// [IN   ] rWearPerDegUm: REAL ｜ 磨损率（µm / (°·额定压力)），需现场标定
// [IN   ] rWearPrevUm  : REAL ｜ 历史累计磨损（µm）
// [IN   ] rWearLimitUm : REAL ｜ 磨损极限（µm，刹车片厚度余量）
// [OUT  ] rWearAddUm   : REAL ｜ 本周期新增磨损（µm）
// [OUT  ] rWearNowUm   : REAL ｜ 累计磨损（µm）
// [OUT  ] rLifeLeftPct : REAL ｜ 剩余寿命（%）
// [OUT  ] bDueReplace  : BOOL ｜ 剩余寿命低于 rReplacePct
// [OUT  ] bValid       : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindYawBrakeWearCalc(rYawTravelDeg := 0.6,
//     rPressBar := 120.0, rPressRated := 150.0, rWearPerDegUm := 0.004,
//     rWearPrevUm := 1820.0, rWearLimitUm := 3000.0,
//     rWearAddUm => rAdd, rWearNowUm => rNow, rLifeLeftPct => rLife,
//     bDueReplace => bDue, bValid => bOk);
// 扫描周期 / scan:   纯函数；随偏航控制周期调用（状态由调用方回灌 rWearPrevUm）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindYawBrakeWearCalc : INT
VAR_INPUT
    rYawTravelDeg  : REAL;
    rPressBar      : REAL;
    rPressRated    : REAL;
    rWearPerDegUm  : REAL;
    rWearPrevUm    : REAL;
    rWearLimitUm   : REAL;
END_VAR
VAR_OUTPUT
    rWearAddUm   : REAL;
    rWearNowUm   : REAL;
    rLifeLeftPct : REAL;
    bDueReplace  : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    rPressRatio : REAL;
    rTravel     : REAL;
END_VAR

FC_DL_WindYawBrakeWearCalc := 0;
rWearAddUm := 0.0;
rWearNowUm := 0.0;
rLifeLeftPct := 0.0;
bDueReplace := FALSE;
bValid := FALSE;

IF (rPressRated > 0.1) AND (rWearPerDegUm >= 0.0) AND (rWearPrevUm >= 0.0)
   AND (rWearLimitUm > 0.0) THEN

    (* 1) 滑移角度取绝对值：反向滑移同样磨损 *)
    rTravel := ABS(rYawTravelDeg);

    (* 2) 压力比：低于额定按比例折减；高于额定封顶 1.5 倍
           （超压长期存在属设定异常，不应让磨损估算无限放大） *)
    rPressRatio := rPressBar / rPressRated;
    IF rPressRatio < 0.0 THEN
        rPressRatio := 0.0;
    END_IF
    IF rPressRatio > 1.5 THEN
        rPressRatio := 1.5;
    END_IF

    (* 3) 新增磨损与累计 *)
    rWearAddUm := rTravel * rWearPerDegUm * rPressRatio;
    rWearNowUm := rWearPrevUm + rWearAddUm;

    (* 4) 剩余寿命 *)
    IF rWearNowUm >= rWearLimitUm THEN
        rLifeLeftPct := 0.0;
        bDueReplace := TRUE;
        FC_DL_WindYawBrakeWearCalc := 2;
    ELSE
        rLifeLeftPct := (rWearLimitUm - rWearNowUm) / rWearLimitUm * 100.0;
        IF rLifeLeftPct < 20.0 THEN
            bDueReplace := TRUE;
        END_IF
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_WindYawBrakeWearCalc := 1;
END_IF

END_FUNCTION
