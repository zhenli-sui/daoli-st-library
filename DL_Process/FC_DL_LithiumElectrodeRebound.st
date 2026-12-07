(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumElectrodeRebound
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   极片辊压回弹率与压实密度损失：
 *      回弹率 = (回弹后厚度 − 辊缝厚度)/辊缝厚度；密度损失 = (1 − 辊缝/回弹后)×100。
 *      为什么回弹必须单独算：辊缝设的是"压下量"，极片出辊后会弹性回复 3%~8%，
 *      按辊缝厚度反算压实密度会系统性偏高，涂布面密度合格但能量密度对不上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 辊缝厚度 µm、回弹后实测 µm、目标压实密度 g/cm³
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fGapUm         : REAL                       ｜ 辊缝设定厚度 µm
// [IN  ] fMeasUm        : REAL                       ｜ 回弹后实测厚度 µm
// [IN  ] fTargetDensity : REAL                       ｜ 目标压实密度 g/cm³
// [OUT ] fReboundPct    : REAL                       ｜ 回弹率 %
// [OUT ] fDensityLossPct : REAL                       ｜ 压实密度损失 %
// [OUT ] fActDensity    : REAL                       ｜ 按实测厚度折算的压实密度 g/cm³
// [OUT ] bHigh          : BOOL                       ｜ 回弹率 > 8%
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fRatio         : REAL                       ｜ 辊缝/实测 厚度比
// 计算口径 / formula: r=(t_m−t_g)/t_g；Δρ=(1−t_g/t_m)·100
// 调用示例 / usage:
//   bV := FC_DL_LithiumElectrodeRebound(fGapUm := 120.0, fMeasUm := 126.0, fTargetDensity := 3.40,
//                 fReboundPct => fR, fDensityLossPct => fD, bHigh => bH, bOk => bOk);
//         // 回弹 5.0%；压实密度损失 4.76%
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumElectrodeRebound : BOOL
VAR_INPUT
    fGapUm         : REAL                      ;  // 辊缝设定厚度 µm / Roll gap thickness
    fMeasUm        : REAL                      ;  // 回弹后实测厚度 µm / Measured thickness after spring-back
    fTargetDensity : REAL                      ;  // 目标压实密度 g/cm³ / Target compaction density
END_VAR
VAR_OUTPUT
    fReboundPct    : REAL                      ;  // 回弹率 % / Spring-back ratio
    fDensityLossPct : REAL                      ;  // 压实密度损失 % / Compaction density loss
    fActDensity    : REAL                      ;  // 按实测厚度折算的压实密度 g/cm³ / Density implied by measured thickness
    bHigh          : BOOL                      ;  // 回弹率 > 8% / Excessive spring-back
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fRatio         : REAL                      ;  // 辊缝/实测 厚度比 / Gap-to-measured ratio
END_VAR
VAR CONSTANT
    DL_RB_MAX            : REAL       := 8.0           ;  // 回弹率告警 % / Spring-back alert
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumElectrodeRebound := FALSE;
bOk := FALSE; bHigh := FALSE;
fReboundPct := 0.0; fDensityLossPct := 0.0; fActDensity := 0.0;

(* 段 1：全域闸 *)
IF (fGapUm < 30.0) OR (fGapUm > 350.0) THEN RETURN; END_IF;           // 辊缝越界 / Gap out of range
IF (fMeasUm < fGapUm) OR (fMeasUm > 450.0) THEN RETURN; END_IF;       // 实测须 ≥ 辊缝 / Measured must exceed gap
IF (fTargetDensity < 1.0) OR (fTargetDensity > 4.5) THEN RETURN; END_IF;  // 密度越界 / Density out of range
IF fGapUm <= 0.0 THEN RETURN; END_IF;                                 // 防除零 / Division guard

(* 段 2：回弹与密度 *)
fRatio := fGapUm / fMeasUm;
fReboundPct := (fMeasUm - fGapUm) / fGapUm * 100.0;
fDensityLossPct := (1.0 - fRatio) * 100.0;
fActDensity := fTargetDensity * fRatio;                                // 厚度增加→密度按比例下降 / Density scales with gap ratio

bHigh := fReboundPct > DL_RB_MAX;
bOk := TRUE;
FC_DL_LithiumElectrodeRebound := bOk;

END_FUNCTION
