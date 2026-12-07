(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainPullDownTime
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   货物降温时间（集总热容模型）：以时间常数 τ = m·cp/(h·A) 度量"货物自身散热快慢"，
 *      再按 τ·ln((T0−T库)/(T终−T库)) 得降到目标温度所需时间。适用于单件尺寸较小、
 *      内部导热不是瓶颈的包装货；整托盘大块冻品要改用导热控制解，本式会低估。
 *      注意：这是"货物侧"的时间，与机组制冷量无关，两者取大值才是实际可行时间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入货物质量/比热/表面换热系数/表面积与初温、库温、目标温度；输出时间常数与降温时长
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMassKg        : REAL                     ｜ 单件/批质量 kg
// [IN  ] fCpKjKgK       : REAL                     ｜ 比热 kJ/(kg·K)
// [IN  ] fHConv         : REAL                     ｜ 表面换热系数 W/(m²·K)
// [IN  ] fSurfaceM2     : REAL                     ｜ 换热表面积 m²
// [IN  ] fT0C           : REAL                     ｜ 入库初温 °C
// [IN  ] fRoomC         : REAL                     ｜ 库温 °C
// [IN  ] fTargetC       : REAL                     ｜ 目标中心温度 °C
// [OUT ] fTauH          : REAL                     ｜ 时间常数 h
// [OUT ] fCoolH         : REAL                     ｜ 降温时长 h
// [OUT ] fRatio         : REAL                     ｜ t/τ 比值
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fDenom         : REAL                     ｜ 换热能力 W/K
// 计算口径 / formula:
//   τ = m·cp·1000/(h·A)/3600 h；t = τ·ln((T0−T库)/(T终−T库))
// 调用示例 / usage:
//   r := FC_DL_ColdChainPullDownTime(fMassKg := 1000.0, fCpKjKgK := 3.3, fHConv := 15.0,
//                fSurfaceM2 := 12.0, fT0C := 25.0, fRoomC := -18.0,
//                fTargetC := -15.0, fTauH => 5.0926, fCoolH => 13.5595,
//                fRatio => 2.6626, bOk => TRUE);
//   // τ=5.09 h，降温 13.6 h（t/τ=2.663） → fTauH=5.0926；fCoolH=13.5595；fRatio=2.6626；bOk=TRUE
// 扫描周期 / scan:  货物入库前预排库位时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainPullDownTime : BOOL
VAR_INPUT
    fMassKg        : REAL                      ;  // 单件/批质量 kg / Mass
    fCpKjKgK       : REAL                      ;  // 比热 kJ/(kg·K) / Cp
    fHConv         : REAL                      ;  // 表面换热系数 W/(m²·K) / h
    fSurfaceM2     : REAL                      ;  // 换热表面积 m² / Area
    fT0C           : REAL                      ;  // 入库初温 °C / Initial temp
    fRoomC         : REAL                      ;  // 库温 °C / Room temp
    fTargetC       : REAL                      ;  // 目标中心温度 °C / Target
END_VAR
VAR_OUTPUT
    fTauH          : REAL                      ;  // 时间常数 h / Tau
    fCoolH         : REAL                      ;  // 降温时长 h / Cool hours
    fRatio         : REAL                      ;  // t/τ 比值 / Ratio
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fDenom         : REAL                      ;  // 换热能力 W/K / hA
END_VAR
VAR CONSTANT
    DL_CC_TAU_MAX             : REAL     := 500.0            ;  // 时间常数上限 h / Tau cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainPullDownTime := FALSE;
fTauH := 0.0; fCoolH := 0.0; fRatio := 0.0; bOk := FALSE;

(* 段 1：域闸 *)
IF fMassKg <= 0.0 THEN RETURN; END_IF;
IF fCpKjKgK <= 0.0 THEN RETURN; END_IF;
IF fHConv <= 0.0 THEN RETURN; END_IF;
IF fSurfaceM2 <= 0.0 THEN RETURN; END_IF;

(* 段 2：温度序必须 初温 > 目标 > 库温（否则对数为负或无意义） *)
IF fTargetC <= fRoomC THEN RETURN; END_IF;
IF fT0C <= fTargetC THEN RETURN; END_IF;

(* 段 3：时间常数 h *)
fDenom := fHConv * fSurfaceM2;
fTauH := fMassKg * fCpKjKgK * 1000.0 / fDenom / 3600.0;
IF (fTauH <= 0.0) OR (fTauH > DL_CC_TAU_MAX) THEN RETURN; END_IF;

(* 段 4：集总热容解 *)
fCoolH := fTauH * LN((fT0C - fRoomC) / (fTargetC - fRoomC));
fRatio := fCoolH / fTauH;

bOk := TRUE;
FC_DL_ColdChainPullDownTime := bOk;
END_FUNCTION
