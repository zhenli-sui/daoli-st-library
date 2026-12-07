(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundryGatingRatioCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   浇注系统截面积反算：由浇注重量、浇注时间、内浇道出口速度得体积流量，除以速度
 *      得内浇道总面积，再按减压式（直:横:内 = 0.55:0.8:1）分配直浇道与横浇道。
 *      充型速度是铸件质量的第一决定项：太快冲砂夹渣，太慢冷隔浇不足，这条算式把
 *      "凭手感开的浇口"变成可复现的数字。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入浇注重量、浇注时间、内浇道出口速度、铁水密度；输出内浇道总面积与分配
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPourMassKg    : REAL                     ｜ 浇注重量 kg
// [IN  ] fPourTimeS     : REAL                     ｜ 浇注时间 s
// [IN  ] fVelMs         : REAL                     ｜ 内浇道出口速度 m/s
// [IN  ] fRhoKgM3       : REAL                     ｜ 铁水密度 kg/m³
// [OUT ] fGateMm2       : REAL                     ｜ 内浇道总面积 mm²
// [OUT ] fRunnerMm2     : REAL                     ｜ 横浇道总面积 mm²
// [OUT ] fSprueMm2      : REAL                     ｜ 直浇道面积 mm²
// [OUT ] fRateKgs       : REAL                     ｜ 浇注速率 kg/s
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fFlowM3S       : REAL                     ｜ 体积流量 m³/s
// 计算口径 / formula:
//   Q = (m/ρ)/t；A内 = Q/v；A横 = 0.8×A内；A直 = 0.55×A内（减压式）
// 调用示例 / usage:
//   r := FC_DL_FoundryGatingRatioCalc(fPourMassKg := 25.0, fPourTimeS := 8.0, fVelMs := 0.5,
//                fRhoKgM3 := 7000.0, fGateMm2 => 892.8571, fRunnerMm2 => 714.2857,
//                fSprueMm2 => 491.0714, fRateKgs => 3.125, bOk => TRUE);
//   // 流量 4.46e-4 m³/s，内浇道 893 mm²、横浇道 714 mm²、直浇道 491 mm² → fGateMm2=892.8571；fRunnerMm2=714.2857；fSprueMm2=491.0714；fRateKgs=3.125；bOk=TRUE
// 扫描周期 / scan:  新件工艺设计或浇口返修时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundryGatingRatioCalc : BOOL
VAR_INPUT
    fPourMassKg    : REAL                      ;  // 浇注重量 kg / Pour mass
    fPourTimeS     : REAL                      ;  // 浇注时间 s / Pour seconds
    fVelMs         : REAL                      ;  // 内浇道出口速度 m/s / Gate velocity
    fRhoKgM3       : REAL                      ;  // 铁水密度 kg/m³ / Density
END_VAR
VAR_OUTPUT
    fGateMm2       : REAL                      ;  // 内浇道总面积 mm² / Gate area
    fRunnerMm2     : REAL                      ;  // 横浇道总面积 mm² / Runner area
    fSprueMm2      : REAL                      ;  // 直浇道面积 mm² / Sprue area
    fRateKgs       : REAL                      ;  // 浇注速率 kg/s / Pour rate
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fFlowM3S       : REAL                      ;  // 体积流量 m³/s / Flow
END_VAR
VAR CONSTANT
    DL_FD_RUNNER_R            : REAL     := 0.80             ;  // 横浇道/内浇道 / Runner ratio
    DL_FD_SPRUE_R             : REAL     := 0.55             ;  // 直浇道/内浇道 / Sprue ratio
    DL_FD_VEL_MAX             : REAL     := 5.0              ;  // 出口速度上限 m/s / Vel cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundryGatingRatioCalc := FALSE;
fGateMm2 := 0.0; fRunnerMm2 := 0.0; fSprueMm2 := 0.0; fRateKgs := 0.0; bOk := FALSE;

(* 段 1：域闸 *)
IF fPourMassKg <= 0.0 THEN RETURN; END_IF;
IF fPourTimeS <= 0.0 THEN RETURN; END_IF;
IF (fVelMs <= 0.0) OR (fVelMs > DL_FD_VEL_MAX) THEN RETURN; END_IF;
IF fRhoKgM3 <= 0.0 THEN RETURN; END_IF;

(* 段 2：体积流量 m³/s *)
fFlowM3S := (fPourMassKg / fRhoKgM3) / fPourTimeS;

(* 段 3：内浇道总面积（m² → mm² 乘 1e6） *)
fGateMm2 := fFlowM3S / fVelMs * 1.0E6;

(* 段 4：减压式分配 *)
fRunnerMm2 := fGateMm2 * DL_FD_RUNNER_R;
fSprueMm2 := fGateMm2 * DL_FD_SPRUE_R;

fRateKgs := fPourMassKg / fPourTimeS;
bOk := TRUE;
FC_DL_FoundryGatingRatioCalc := bOk;
END_FUNCTION
