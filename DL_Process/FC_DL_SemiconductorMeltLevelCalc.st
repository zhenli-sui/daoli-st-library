(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorMeltLevelCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·熔硅液位
 * 功能 (Function)       :
 *   熔硅液位反算：由坩埚称重与坩埚内径算熔体高度。
 *     m = W − W_empty ；V = m/ρ ；h = V/(π·r²)
 *   ρ 取液态硅 2.53 g/cm³（比固态低 8%，用 2.33 会把液位算低 8%，
 *   导致导流筒下沿与液面距离失控）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 重量含坩埚自重，需先扣除空埚重；内径取熔体液面处
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCrucibleWeightKg : REAL                     ｜ 当前总重 kg（0..400）
// [IN  ] fEmptyKg       : REAL                     ｜ 空坩埚重 kg（0..100）
// [IN  ] fCrucibleDiaMm : REAL                     ｜ 坩埚内径 mm（100..1200）
// [OUT ] fMeltHeightMm  : REAL                     ｜ 熔体高度 mm
// [OUT ] fVolumeL       : REAL                     ｜ 熔体体积 L
// [OUT ] bOk            : BOOL                     ｜ 参数合法
// [LOC ] fMassG         : REAL                     ｜ 熔体质量 g
// [LOC ] fRcm           : REAL                     ｜ 半径 cm
// [LOC ] fVolCm3        : REAL                     ｜ 体积 cm³
// 计算口径 / formula:
//   V = (W−W0)/ρ；h = V/(π·r²)
// 调用示例 / usage:
//   r := FC_DL_SemiconductorMeltLevelCalc(fCrucibleWeightKg := 95.0, fEmptyKg := 12.0, fCrucibleDiaMm := 560.0,
//                fMeltHeightMm => 133.1961, fVolumeL => 32.8063, bOk => TRUE);
//   // 95 kg 总重、空埚 12 kg、内径 560 mm → 32.8 L、高 133.2 mm → fMeltHeightMm=133.1961；fVolumeL=32.8063；bOk=TRUE
// 扫描周期 / scan:  每 2~5 s 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorMeltLevelCalc : BOOL
VAR_INPUT
    fCrucibleWeightKg: REAL                      ;  // 当前总重 kg（0..400） / gross weight
    fEmptyKg       : REAL                      ;  // 空坩埚重 kg（0..100） / empty weight
    fCrucibleDiaMm : REAL                      ;  // 坩埚内径 mm（100..1200） / inner diameter
END_VAR
VAR_OUTPUT
    fMeltHeightMm  : REAL                      ;  // 熔体高度 mm / melt height
    fVolumeL       : REAL                      ;  // 熔体体积 L / melt volume
    bOk            : BOOL                      ;  // 参数合法 / valid
END_VAR
VAR
    fMassG         : REAL                      ;  // 熔体质量 g / melt mass
    fRcm           : REAL                      ;  // 半径 cm / radius cm
    fVolCm3        : REAL                      ;  // 体积 cm³ / volume cm3
END_VAR
VAR CONSTANT
    RHO_MELT                  : REAL     := 2.53             ;  // 液态硅密度 g/cm³ / molten silicon density
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
fMassG := (fCrucibleWeightKg - fEmptyKg) * 1000.0;
bOk := (fMassG > 0.0) AND (fCrucibleDiaMm > 0.0);
IF NOT bOk THEN
    fMeltHeightMm := 0.0;
    fVolumeL := 0.0;
    FC_DL_SemiconductorMeltLevelCalc := FALSE;
    RETURN;
END_IF;

fVolCm3 := fMassG / 2.53;
fVolumeL := fVolCm3 / 1000.0;

fRcm := fCrucibleDiaMm / 20.0;
fMeltHeightMm := fVolCm3 / (3.14159265 * fRcm * fRcm) * 10.0;

FC_DL_SemiconductorMeltLevelCalc := TRUE;
END_FUNCTION
