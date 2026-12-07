(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundryMeltPowerCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   中频感应炉熔炼电耗与功率核算：理论能量 = 显热（cp×ΔT）+ 熔化潜热，除以电效率
 *      得实际取电，再按熔化时长折成功率。用于校核变压器容量选型与每吨铁水电耗台账；
 *      实测电耗长期高于本式 15 % 以上，通常是炉衬变薄、线圈水冷带走过多或功率因数下降。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入每炉铁水质量、起止温度、电效率、熔化时长；输出理论/实际电耗、功率、吨电耗
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMassKg        : REAL                     ｜ 每炉铁水 kg
// [IN  ] fT0C           : REAL                     ｜ 起始温度 °C
// [IN  ] fTpourC        : REAL                     ｜ 出炉温度 °C
// [IN  ] fEff           : REAL                     ｜ 电效率 0.3..0.95
// [IN  ] fTimeH         : REAL                     ｜ 熔化时长 h
// [OUT ] fTheoryKwh     : REAL                     ｜ 理论电耗 kWh
// [OUT ] fActualKwh     : REAL                     ｜ 实际取电 kWh
// [OUT ] fPowerKw       : REAL                     ｜ 平均功率 kW
// [OUT ] fKwhPerT       : REAL                     ｜ 吨铁水电耗 kWh/t
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fEnthalpy      : REAL                     ｜ 单位焓 kJ/kg
// 计算口径 / formula:
//   E理论 = m×(0.75×ΔT + 230)/3600 kWh；E实际 = E理论/η；P = E实际/t；吨电耗 = E实际/(m/1000)
// 调用示例 / usage:
//   r := FC_DL_FoundryMeltPowerCalc(fMassKg := 3000.0, fT0C := 25.0, fTpourC := 1450.0,
//                fEff := 0.65, fTimeH := 1.5, fTheoryKwh => 1082.2917,
//                fActualKwh => 1665.0641, fPowerKw => 1110.0427, fKwhPerT => 555.0214,
//                bOk => TRUE);
//   // 理论 1082.3 kWh、实际 1665.1 kWh、功率 1110.0 kW、吨电耗 555.0 kWh/t → fTheoryKwh=1082.2917；fActualKwh=1665.0641；fPowerKw=1110.0427；fKwhPerT=555.0214；bOk=TRUE
// 扫描周期 / scan:  每炉次结束后调用一次（炉次台账），纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundryMeltPowerCalc : BOOL
VAR_INPUT
    fMassKg        : REAL                      ;  // 每炉铁水 kg / Heat mass
    fT0C           : REAL                      ;  // 起始温度 °C / Start temp
    fTpourC        : REAL                      ;  // 出炉温度 °C / Pour temp
    fEff           : REAL                      ;  // 电效率 0.3..0.95 / Efficiency
    fTimeH         : REAL                      ;  // 熔化时长 h / Melt time
END_VAR
VAR_OUTPUT
    fTheoryKwh     : REAL                      ;  // 理论电耗 kWh / Theory kWh
    fActualKwh     : REAL                      ;  // 实际取电 kWh / Actual kWh
    fPowerKw       : REAL                      ;  // 平均功率 kW / Power
    fKwhPerT       : REAL                      ;  // 吨铁水电耗 kWh/t / kWh per ton
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fEnthalpy      : REAL                      ;  // 单位焓 kJ/kg / Enthalpy
END_VAR
VAR CONSTANT
    DL_FD_CP                  : REAL     := 0.75             ;  // 铁水比热 kJ/(kg·K) / Cp
    DL_FD_LATENT              : REAL     := 230.0            ;  // 熔化潜热 kJ/kg / Latent
    DL_FD_EFF_MIN             : REAL     := 0.30             ;  // 电效率下限 / Eff min
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundryMeltPowerCalc := FALSE;
fTheoryKwh := 0.0; fActualKwh := 0.0; fPowerKw := 0.0; fKwhPerT := 0.0; bOk := FALSE;

(* 段 1：域闸 *)
IF fMassKg <= 0.0 THEN RETURN; END_IF;
IF fTimeH <= 0.0 THEN RETURN; END_IF;
IF (fEff < DL_FD_EFF_MIN) OR (fEff > 0.95) THEN RETURN; END_IF;
IF fTpourC <= fT0C THEN RETURN; END_IF;
IF fT0C < -50.0 THEN RETURN; END_IF;

(* 段 2：单位焓与理论电耗（kJ → kWh 除 3600） *)
fEnthalpy := DL_FD_CP * (fTpourC - fT0C) + DL_FD_LATENT;
fTheoryKwh := fMassKg * fEnthalpy / 3600.0;

(* 段 3：按电效率折实际取电 *)
fActualKwh := fTheoryKwh / fEff;
fPowerKw := fActualKwh / fTimeH;
fKwhPerT := fActualKwh / (fMassKg / 1000.0);

bOk := TRUE;
FC_DL_FoundryMeltPowerCalc := bOk;
END_FUNCTION
