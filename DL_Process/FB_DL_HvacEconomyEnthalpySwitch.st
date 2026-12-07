(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacEconomyEnthalpySwitch
 * 类型 (Type)           : FB（新风/回风焓值切换 · 经济器）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 过渡季「免费供冷」的新回风切换。用焓值而不是温度比较，是因为
 *                         决定除湿负荷的是空气的总热量：新风温度低但湿度高时，其焓值
 *                         可能高于回风，此时引入新风反而增加冷负荷。本件比较新/回风焓值，
 *                         新风焓更低则开大新风阀关小回风阀，反之维持最小新风量；
 *                         带 2 kJ/kg 回差防在两值接近时来回切换、风阀抖动。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 关于经济器（economizer）焓值比较控制的做法、
 *                         GB 50189 公共建筑节能设计标准关于新风比调节的要求独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 焓值为相对干空气的比焓（kJ/kg 干空气），由上层按温湿度算出，
 *                         本件只做比较不做湿度换算。新风阀与回风阀互补（和恒为 100%），
 *                         且新风阀不低于 rMinFreshPct（人员卫生要求）。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能；FALSE 时回到最小新风
// [IN   ] rDt          : REAL ｜ 扫描间隔（秒）
// [IN   ] rOutEnth     : REAL ｜ 新风比焓（kJ/kg）
// [IN   ] rRetEnth     : REAL ｜ 回风比焓（kJ/kg）
// [IN   ] rMinFreshPct : REAL ｜ 最小新风阀位（%），典型 20
// [IN   ] rDbKj        : REAL ｜ 焓差回差（kJ/kg），典型 2.0
// [IN   ] rRatePctPerSec : REAL ｜ 风阀变化率（%/s），典型 20
// [OUT  ] rFreshDamper : REAL ｜ 新风阀位（%），回风阀 = 100 - 本值
// [OUT  ] bFreeCooling : BOOL ｜ 处于免费供冷（全新风）状态
// [OUT  ] bSwitchBlocked : BOOL ｜ 焓差在回差带内，保持原状态
// [OUT  ] rEnthDiff   : REAL ｜ 回风焓 − 新风焓（正值为新风更冷）
// 计算口径 / formula: 新风焓 < 回风焓 − 回差 → 全开新风；新风焓 > 回风焓 + 回差 → 最小新风
// 调用示例 / usage: fbEc(bEn := TRUE, rDt := rScanDt, rOutEnth := rHo, rRetEnth := rHr,
//   rMinFreshPct := 20.0, rDbKj := 2.0, rRatePctPerSec := 20.0);
//   新风阀 := fbEc.rFreshDamper; 回风阀 := 100.0 - fbEc.rFreshDamper
// 扫描周期 / scan:   每周期调用；建议 1 s 任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacEconomyEnthalpySwitch
VAR_INPUT
    bEn            : BOOL;
    rDt            : REAL;
    rOutEnth       : REAL;
    rRetEnth       : REAL;
    rMinFreshPct   : REAL;
    rDbKj          : REAL;
    rRatePctPerSec : REAL;
END_VAR
VAR_OUTPUT
    rFreshDamper   : REAL;
    bFreeCooling   : BOOL;
    bSwitchBlocked : BOOL;
    rEnthDiff      : REAL;
END_VAR
VAR
    bFirst : BOOL;
    rStep  : REAL;
    rMaxStep : REAL;
    rMin   : REAL;
    rDb    : REAL;
    rTarget: REAL;
    rOut   : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rFreshDamper := 20.0;
    bFreeCooling := FALSE;
END_IF;

IF NOT bEn THEN
    rFreshDamper := rMinFreshPct;
    IF rFreshDamper < 0.0 THEN
        rFreshDamper := 0.0;
    END_IF;
    IF rFreshDamper > 100.0 THEN
        rFreshDamper := 100.0;
    END_IF;
    bFreeCooling := FALSE;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

rMaxStep := rRatePctPerSec * rStep;
IF rMaxStep < 0.01 THEN
    rMaxStep := 0.01;
END_IF;

rMin := rMinFreshPct;
IF rMin < 0.0 THEN
    rMin := 0.0;
END_IF;
IF rMin > 100.0 THEN
    rMin := 100.0;
END_IF;

rDb := rDbKj;
IF rDb < 0.0 THEN
    rDb := 0.0;
END_IF;

rEnthDiff := rRetEnth - rOutEnth;
bSwitchBlocked := FALSE;

(* 状态机式判定：只有明确越过回差才切，否则保持当前状态 *)
IF bFreeCooling THEN
    IF rOutEnth > (rRetEnth + rDb) THEN
        bFreeCooling := FALSE;
    ELSE
        bSwitchBlocked := TRUE;                (* 仍在新风更冷侧或无明确反向证据 *)
    END_IF;
ELSE
    IF rOutEnth < (rRetEnth - rDb) THEN
        bFreeCooling := TRUE;
    ELSE
        bSwitchBlocked := TRUE;
    END_IF;
END_IF;

IF bFreeCooling THEN
    rTarget := 100.0;
ELSE
    rTarget := rMin;
END_IF;

(* 风阀限速 *)
rOut := rFreshDamper;
IF (rTarget - rFreshDamper) > rMaxStep THEN
    rOut := rFreshDamper + rMaxStep;
ELSIF (rFreshDamper - rTarget) > rMaxStep THEN
    rOut := rFreshDamper - rMaxStep;
ELSE
    rOut := rTarget;
END_IF;

IF rOut < rMin THEN
    rOut := rMin;
END_IF;
IF rOut > 100.0 THEN
    rOut := 100.0;
END_IF;

rFreshDamper := rOut;

END_FUNCTION_BLOCK
