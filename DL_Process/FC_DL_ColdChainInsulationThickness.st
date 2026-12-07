(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainInsulationThickness
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   防结露的最小保温厚度：先由库外温度与相对湿度算露点，再把"外表面温度 = 露点+1 K"
 *      作为边界条件，由平板导热与外表面对流平衡解出厚度。这是下限而不是经济厚度——
 *      冷库按它做会漏冷严重，但低于它一定结露，结露后保温层吸水、λ 上升，形成正反馈。
 *      计算用 Magnus 露点式（a=17.27, b=237.7）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入导热系数、库内/外温度、库外相对湿度、外表面换热系数；输出露点、目标表面温度、最小厚度
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLambda        : REAL                     ｜ 导热系数 W/(m·K)
// [IN  ] fTinC          : REAL                     ｜ 库内温度 °C
// [IN  ] fToutC         : REAL                     ｜ 库外温度 °C
// [IN  ] fRhPct         : REAL                     ｜ 库外相对湿度 %
// [IN  ] fHOut          : REAL                     ｜ 外表面换热系数 W/(m²·K)
// [OUT ] fDewC          : REAL                     ｜ 露点 °C
// [OUT ] fSurfTargetC   : REAL                     ｜ 目标表面温度 °C
// [OUT ] fThickMm       : REAL                     ｜ 最小厚度 mm
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fGam           : REAL                     ｜ 中间量 γ
// [LOC ] fThickM        : REAL                     ｜ 厚度 m
// 计算口径 / formula:
//   γ = 17.27·T外/(237.7+T外) + ln(RH)；露点 = 237.7γ/(17.27−γ)；δ = λ·|T内−T外|/(h·(T外−T表))
// 调用示例 / usage:
//   r := FC_DL_ColdChainInsulationThickness(fLambda := 0.024, fTinC := -25.0, fToutC := 32.0,
//                fRhPct := 70.0, fHOut := 8.0, fDewC => 25.8248,
//                fSurfTargetC => 26.8248, fThickMm => 33.042, bOk => TRUE);
//   // 露点 25.8 °C，目标表面 26.8 °C，最小厚度 33.0 mm（仅防结露下限） → fDewC=25.8248；fSurfTargetC=26.8248；fThickMm=33.042；bOk=TRUE
// 扫描周期 / scan:  冷库设计选型时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainInsulationThickness : BOOL
VAR_INPUT
    fLambda        : REAL                      ;  // 导热系数 W/(m·K) / Lambda
    fTinC          : REAL                      ;  // 库内温度 °C / Inside temp
    fToutC         : REAL                      ;  // 库外温度 °C / Outside temp
    fRhPct         : REAL                      ;  // 库外相对湿度 % / RH percent
    fHOut          : REAL                      ;  // 外表面换热系数 W/(m²·K) / h outside
END_VAR
VAR_OUTPUT
    fDewC          : REAL                      ;  // 露点 °C / Dew point
    fSurfTargetC   : REAL                      ;  // 目标表面温度 °C / Surface target
    fThickMm       : REAL                      ;  // 最小厚度 mm / Thickness
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fGam           : REAL                      ;  // 中间量 γ / Gamma
    fThickM        : REAL                      ;  // 厚度 m / Thickness m
END_VAR
VAR CONSTANT
    DL_CC_MAGNUS_A            : REAL     := 17.27            ;  // Magnus 系数 a / Magnus a
    DL_CC_MAGNUS_B            : REAL     := 237.7            ;  // Magnus 系数 b °C / Magnus b
    DL_CC_SURF_MARGIN         : REAL     := 1.0              ;  // 表面温度裕量 K / Margin
    DL_CC_THICK_MAX           : REAL     := 500.0            ;  // 厚度上限 mm / Thickness cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainInsulationThickness := FALSE;
fDewC := 0.0; fSurfTargetC := 0.0; fThickMm := 0.0; bOk := FALSE;

(* 段 1：域闸（库外必须比库内热，否则无结露问题） *)
IF fLambda <= 0.0 THEN RETURN; END_IF;
IF fHOut <= 0.0 THEN RETURN; END_IF;
IF fTinC >= fToutC THEN RETURN; END_IF;
IF (fRhPct < 5.0) OR (fRhPct > 100.0) THEN RETURN; END_IF;

(* 段 2：Magnus 露点 *)
fGam := DL_CC_MAGNUS_A * fToutC / (DL_CC_MAGNUS_B + fToutC) + LN(fRhPct / 100.0);
fDewC := DL_CC_MAGNUS_B * fGam / (DL_CC_MAGNUS_A - fGam);

(* 段 3：目标表面温度（露点 + 裕量）；若已高于库外温度说明条件不成立 *)
fSurfTargetC := fDewC + DL_CC_SURF_MARGIN;
IF fSurfTargetC >= fToutC THEN
    fThickMm := 0.0;
    bOk := TRUE;
    FC_DL_ColdChainInsulationThickness := TRUE;
    RETURN;
END_IF;

(* 段 4：平板导热平衡解厚度 *)
fThickM := fLambda * ABS(fTinC - fToutC) / (fHOut * (fToutC - fSurfTargetC));
fThickMm := fThickM * 1000.0;
IF fThickMm > DL_CC_THICK_MAX THEN RETURN; END_IF;

bOk := TRUE;
FC_DL_ColdChainInsulationThickness := bOk;
END_FUNCTION
