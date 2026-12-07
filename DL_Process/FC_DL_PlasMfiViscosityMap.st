(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasMfiViscosityMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   熔体流动速率（MFR）到相对流动性/表观黏度的换算（含温度修正）。
 *     FI = (MFR/MFR_ref)^0.8 · exp[ −Ea/R·(1/T − 1/T_ref) ]，T 为绝对温度。
 *     0.8 次幂：MFR 与黏度不是线性反比（MFR 按 10 min 通过质量计，与剪切速率相关），
 *     直接取 MFR 比值会把流动性差异放大，现场表现为"换料后注射压力估不准"。
 *     温度项用 Arrhenius：升温 10 ℃ 通常使黏度降 15~25%，Ea/R 由材料手册给出（PET 约 6000 K）。
 *     本件只给相对量，不做流变曲线拟合。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : MFR g/10min；温度 ℃；Ea/R 单位 K（0..20000）
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMfi           : REAL                   ｜ 目标材料 MFR g/10min
// [IN  ] fMfiRef        : REAL                   ｜ 基准材料 MFR g/10min
// [IN  ] fTempC         : REAL                   ｜ 实际熔体温度 ℃
// [IN  ] fTempRefC      : REAL                   ｜ 基准熔体温度 ℃
// [IN  ] fEaOverR       : REAL                   ｜ 活化能/气体常数 K
// [OUT ] fFlowIndex     : REAL                   ｜ 相对流动性指数（1 = 基准）
// [OUT ] fViscRatio     : REAL                   ｜ 相对表观黏度
// [OUT ] bStiffer       : BOOL                   ｜ 黏度高于基准 1.5 倍
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fRatio         : REAL                   ｜ MFR 比
// [LOC ] fArr           : REAL                   ｜ Arrhenius 指数
// 计算口径 / formula: FI = (MFR/MFRref)^0.8 · exp[−Ea/R·(1/T−1/Tref)] ；η_rel = 1/FI
// 调用示例 / usage:
//   bV := FC_DL_PlasMfiViscosityMap(fMfi := 25.0, fMfiRef := 18.0, fTempC := 240.0,
//             fTempRefC := 230.0, fEaOverR := 6000.0,
//             fFlowIndex => fFI, fViscRatio => fVR, bStiffer => bS, bOk => bOk);
//     // FI = 1.389^0.8 × exp(−6000×(1/513.15−1/503.15)) = 1.301 × 1.262 = 1.64 → 明显更稀（升温 10 ℃ 起主导）
// 扫描周期 / scan:  换料或调温后一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasMfiViscosityMap : BOOL
VAR_INPUT
    fMfi           : REAL                  ;  // 目标材料 MFR g/10min / Target material MFR
    fMfiRef        : REAL                  ;  // 基准材料 MFR g/10min / Reference material MFR
    fTempC         : REAL                  ;  // 实际熔体温度 ℃ / Actual melt temperature in Celsius
    fTempRefC      : REAL                  ;  // 基准熔体温度 ℃ / Reference melt temperature in Celsius
    fEaOverR       : REAL                  ;  // 活化能/气体常数 K / Activation energy over gas constant in kelvin
END_VAR
VAR_OUTPUT
    fFlowIndex     : REAL                  ;  // 相对流动性指数（1 = 基准） / Relative flow index, one means reference
    fViscRatio     : REAL                  ;  // 相对表观黏度 / Relative apparent viscosity
    bStiffer       : BOOL                  ;  // 黏度高于基准 1.5 倍 / Viscosity above 1.5 times reference
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fRatio         : REAL                  ;  // MFR 比 / MFR ratio
    fArr           : REAL                  ;  // Arrhenius 指数 / Arrhenius exponent
END_VAR
VAR CONSTANT
    DL_MFI_EXP           : REAL       := 0.8           ;  // MFR 幂指数 / MFR power exponent
    DL_KELVIN            : REAL       := 273.15        ;  // 摄氏度转开尔文 / Celsius to kelvin offset
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasMfiViscosityMap := FALSE;
bOk := FALSE; bStiffer := FALSE;
fFlowIndex := 0.0; fViscRatio := 0.0;

(* 段 1：全域闸 *)
IF (fMfi <= 0.0) OR (fMfi > 500.0) THEN RETURN; END_IF;              // MFR 越界 / MFR out of range
IF (fMfiRef <= 0.0) OR (fMfiRef > 500.0) THEN RETURN; END_IF;        // 基准 MFR 越界 / Reference MFR out of range
IF (fTempC < 140.0) OR (fTempC > 400.0) THEN RETURN; END_IF;         // 实际温度越界 / Temperature out of range
IF (fTempRefC < 140.0) OR (fTempRefC > 400.0) THEN RETURN; END_IF;   // 基准温度越界 / Reference temperature out of range
IF (fEaOverR < 0.0) OR (fEaOverR > 20000.0) THEN RETURN; END_IF;     // 活化能越界 / Activation energy out of range

(* 段 2：计算（两温度经闸后恒 >0 K，取倒数安全） *)
fRatio := fMfi / fMfiRef;                                            // MFR 比 / MFR ratio
fArr := -fEaOverR * (1.0 / (fTempC + DL_KELVIN) - 1.0 / (fTempRefC + DL_KELVIN));  // Arrhenius 指数 / Arrhenius exponent
fFlowIndex := EXP(DL_MFI_EXP * LN(fRatio)) * EXP(fArr);              // 相对流动性 / Relative flow index
IF fFlowIndex <= 0.0 THEN RETURN; END_IF;                            // 防除零 / Division guard
fViscRatio := 1.0 / fFlowIndex;                                      // 相对黏度 / Relative viscosity
bStiffer := fViscRatio > 1.5;                                        // 明显偏稠 / Markedly stiffer
bOk := TRUE;
FC_DL_PlasMfiViscosityMap := bOk;

END_FUNCTION
