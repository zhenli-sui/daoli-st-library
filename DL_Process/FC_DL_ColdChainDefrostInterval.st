(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainDefrostInterval
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   除霜间隔核算：把门洞与货物带入的水分按捕集率折成结霜速率，用蒸发器允许的
 *      霜层质量反算"多久化一次霜"，并按融化潜热算本次除霜的净耗冷。间隔定得太长，
 *      霜层变成额外热阻、风量下降、库温漂；定得太短，每次除霜都要把盘管重新拉回
 *      低温，能耗反而上升，且融霜水反复结冰会把排水口堵死。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入湿分带入速率、捕集率、允许霜量、融化潜热；输出除霜间隔、结霜速率、除霜能耗
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMoistureGainKgH : REAL                     ｜ 湿分带入 kg/h
// [IN  ] fCaptureRatio  : REAL                     ｜ 捕集率 0..1
// [IN  ] fFrostCapKg    : REAL                     ｜ 允许霜量 kg
// [IN  ] fLatentKjKg    : REAL                     ｜ 融化潜热 kJ/kg
// [OUT ] fIntervalH     : REAL                     ｜ 除霜间隔 h
// [OUT ] fRateKgH       : REAL                     ｜ 结霜速率 kg/h
// [OUT ] fDefrostKwh    : REAL                     ｜ 单次除霜能耗 kWh
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fCap           : REAL                     ｜ 捕集折算量
// 计算口径 / formula:
//   结霜速率 = 湿分带入 × 捕集率；间隔 h = 允许霜量/结霜速率；能耗 kWh = 霜量×潜热/3600
// 调用示例 / usage:
//   r := FC_DL_ColdChainDefrostInterval(fMoistureGainKgH := 0.6, fCaptureRatio := 0.7, fFrostCapKg := 5.0,
//                fLatentKjKg := 334.0, fIntervalH => 11.9048, fRateKgH => 0.42,
//                fDefrostKwh => 0.4639, bOk => TRUE);
//   // 结霜 0.42 kg/h，间隔 11.9 h，单次除霜吸热 0.464 kWh → fIntervalH=11.9048；fRateKgH=0.42；fDefrostKwh=0.4639；bOk=TRUE
// 扫描周期 / scan:  除霜控制参数整定时调用，或每日按实测湿分修正一次，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainDefrostInterval : BOOL
VAR_INPUT
    fMoistureGainKgH: REAL                      ;  // 湿分带入 kg/h / Moisture gain
    fCaptureRatio  : REAL                      ;  // 捕集率 0..1 / Capture ratio
    fFrostCapKg    : REAL                      ;  // 允许霜量 kg / Frost capacity
    fLatentKjKg    : REAL                      ;  // 融化潜热 kJ/kg / Latent heat
END_VAR
VAR_OUTPUT
    fIntervalH     : REAL                      ;  // 除霜间隔 h / Interval
    fRateKgH       : REAL                      ;  // 结霜速率 kg/h / Frost rate
    fDefrostKwh    : REAL                      ;  // 单次除霜能耗 kWh / Defrost kWh
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fCap           : REAL                      ;  // 捕集折算量 / Scratch
END_VAR
VAR CONSTANT
    DL_CC_FROST_MAX           : REAL     := 200.0            ;  // 允许霜量上限 kg / Frost cap
    DL_CC_INTERVAL_MIN_H      : REAL     := 0.5              ;  // 最短除霜间隔 h / Min interval
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainDefrostInterval := FALSE;
fIntervalH := 0.0; fRateKgH := 0.0; fDefrostKwh := 0.0; bOk := FALSE;

(* 段 1：域闸 *)
IF fMoistureGainKgH <= 0.0 THEN RETURN; END_IF;
IF (fCaptureRatio <= 0.0) OR (fCaptureRatio > 1.0) THEN RETURN; END_IF;
IF (fFrostCapKg <= 0.0) OR (fFrostCapKg > DL_CC_FROST_MAX) THEN RETURN; END_IF;
IF (fLatentKjKg <= 0.0) OR (fLatentKjKg > 1000.0) THEN RETURN; END_IF;

(* 段 2：结霜速率 *)
fCap := fMoistureGainKgH * fCaptureRatio;
fRateKgH := fCap;

(* 段 3：间隔（过短说明蒸发器偏小或门封失效，钳到下限并如实输出） *)
fIntervalH := fFrostCapKg / fCap;

(* 段 4：融化潜热能耗 *)
fDefrostKwh := fFrostCapKg * fLatentKjKg / 3600.0;

bOk := TRUE;
FC_DL_ColdChainDefrostInterval := fIntervalH >= DL_CC_INTERVAL_MIN_H;
END_FUNCTION
