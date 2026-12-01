(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmeltDissolvingDilutionCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 熔融物溶解稀释比与绿液碱浓达标量核算。两出口：
 *                         ① 注水量 —— 熔融物（熔融态 Na2CO3/Na2S 混合物）进溶解槽必须
 *                            稀释到绿液目标碱浓。注水不足则绿液碱浓过高、下游苛化反应
 *                            不均匀；注水过量则碱浓被稀释，蒸煮有效碱不足；
 *                         ② 绿液体积 —— 按碱质量守恒反算的达标绿液总量，用于溶解槽液位
 *                            上限联锁与送液泵排量给定。
 *                         工艺背景：熔融物遇水会发生剧烈汽化（爆鸣），故注水量必须严格按
 *                         碱守恒计算，不能凭液位经验补水；本件只算量，爆鸣防护由时序件负责。
 * 入参表 (Inputs)       : fSmeltMass   熔融物质量 [t] 典型 10.0
 *                         fSmeltAlkali 熔融物含碱（以 Na2O 计）[%] 典型 30.0
 *                         fTargetConc  绿液目标碱浓 [g/L] 典型 150.0
 * 出参表 (Outputs)      : fWaterAdd 注水量 [m3] ｜ fGreenLiquorVol 绿液体积 [m3] ｜ bValid
 * 单位 (Units)          : 质量 [t] 与 [kg] ｜ 含碱 [%] ｜ 碱浓 [g/L] ｜ 体积 [m3] ｜
 *                         熔融物密度 [t/m3]
 * 手算算例 (Example)    : fSmeltMass = 10.0 t，fSmeltAlkali = 30.0 %，fTargetConc = 150.0 g/L
 *                         常数：熔融物密度 2.0 t/m3，t 转 kg 系数 1000.0，g/L 转 kg/m3 系数 1.0
 *                         ① 熔融物质量 = 10.0 x 1000.0 = 10000.0000 kg
 *                         ② 碱质量 = 10000.0 x 30.0 / 100.0 = 3000.0000 kg
 *                         ③ 达标绿液体积 = 3000.0 x 1000.0 / 150.0 / 1000.0
 *                            = 3000000.0 / 150.0 / 1000.0 = 20.0000 m3
 *                         ④ 熔融物自身体积 = 10.0 / 2.0 = 5.0000 m3
 *                         ⑤ 注水量 = 20.0 - 5.0 = 15.0000 m3
 *                         ⑥ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 目标碱浓过小（< 10 g/L）/
 *                         质量与含碱越域 / 出口非有限，均置 bValid = FALSE 且两出口改写
 *                         安全值 0.0（不注水，避免爆鸣；绿液体积报零由上层按不可信处理）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 5 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 目标碱浓先钳到
 *                         >= 10.0 g/L 再作分母，熔融物密度为常量 2.0
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 36/40
 *============================================================================*)
FUNCTION FC_DL_SmeltDissolvingDilutionCalc : BOOL
VAR_INPUT
    fSmeltMass   : LREAL;   // 熔融物质量 [t] / Smelt mass [tonne]
    fSmeltAlkali : LREAL;   // 熔融物含碱（以 Na2O 计）[%] / Alkali content of smelt [percent]
    fTargetConc  : LREAL;   // 绿液目标碱浓 [g/L] / Target green liquor alkalinity [g per litre]
END_VAR
VAR_OUTPUT
    fWaterAdd      : LREAL;   // 注水量 [m3] / Dilution water volume [m3]
    fGreenLiquorVol: LREAL;   // 绿液体积 [m3] / Green liquor volume [m3]
    bValid         : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fMassKg  : LREAL := 0.0;  // 熔融物质量 [kg] / Smelt mass [kg]
    _fAlkKg   : LREAL := 0.0;  // 碱质量 [kg] / Alkali mass [kg]
    _fConcSm  : LREAL := 0.0;  // 目标碱浓副本（已钳定）[g/L] / Clamped target alkalinity
    _fGlVol   : LREAL := 0.0;  // 绿液体积意图 [m3] / Green liquor volume intent [m3]
    _fSmVol   : LREAL := 0.0;  // 熔融物自身体积 [m3] / Smelt own volume [m3]
    _fWater   : LREAL := 0.0;  // 注水量意图 [m3] / Dilution water intent [m3]
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_SDD_T_TO_KG : LREAL := 1000.0;   // t 转 kg 系数 [kg/t] / Tonne to kilogram factor
    DL_SDD_PCT     : LREAL := 100.0;    // 百分数换算基数 [%] / Percent conversion base
    DL_SDD_GL_K    : LREAL := 1000.0;   // g/L 与 kg/m3 换算系数 [-] / Gram per litre to kg per m3
    DL_SDD_RHO_SM  : LREAL := 2.0;      // 熔融物密度 [t/m3] / Smelt density [tonne per m3]
    DL_SDD_CONC_MIN: LREAL := 10.0;     // 目标碱浓分母保护下限 [g/L] / Alkalinity floor [g/L]
    DL_SDD_CONC_MAX: LREAL := 400.0;    // 目标碱浓上限 [g/L] / Alkalinity ceiling [g/L]
    DL_SDD_MASS_MAX: LREAL := 200.0;    // 熔融物质量上限 [t] / Smelt mass ceiling [tonne]
    DL_SDD_ALK_MAX : LREAL := 100.0;    // 含碱上限 [%] / Alkali content ceiling
    DL_SDD_VOL_MAX : LREAL := 5000.0;   // 体积量程上限 [m3] / Volume range ceiling
    DL_SDD_ZERO    : LREAL := 0.0;      // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：注水量不得以污染值下发（不注水最安全，R19） ---*)
fWaterAdd       := 0.0;   // 注水安全值：不注水 [m3] / Fail-safe no water
fGreenLiquorVol := 0.0;   // 绿液体积安全值 [m3] / Safe green liquor volume
bValid          := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fSmeltMass <> fSmeltMass) OR ((fSmeltMass - fSmeltMass) <> (fSmeltMass - fSmeltMass)) THEN _bFin := FALSE; END_IF
IF (fSmeltAlkali <> fSmeltAlkali) OR ((fSmeltAlkali - fSmeltAlkali) <> (fSmeltAlkali - fSmeltAlkali)) THEN _bFin := FALSE; END_IF
IF (fTargetConc <> fTargetConc) OR ((fTargetConc - fTargetConc) <> (fTargetConc - fTargetConc)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：质量、含碱、目标碱浓必须落量程 ---*)
_bDom := TRUE;
IF (fSmeltMass <= DL_SDD_ZERO) OR (fSmeltMass > DL_SDD_MASS_MAX) THEN _bDom := FALSE; END_IF
IF (fSmeltAlkali <= DL_SDD_ZERO) OR (fSmeltAlkali > DL_SDD_ALK_MAX) THEN _bDom := FALSE; END_IF
IF (fTargetConc < DL_SDD_CONC_MIN) OR (fTargetConc > DL_SDD_CONC_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：碱守恒求达标绿液体积（分母已钳定） ---*)
_fMassKg := fSmeltMass * DL_SDD_T_TO_KG;
_fAlkKg  := _fMassKg * fSmeltAlkali / DL_SDD_PCT;
_fConcSm := fTargetConc;
IF _fConcSm < DL_SDD_CONC_MIN THEN _fConcSm := DL_SDD_CONC_MIN; END_IF   // R4 除零保护
_fGlVol  := _fAlkKg * DL_SDD_GL_K / _fConcSm / DL_SDD_GL_K;             // 单位自洽约简
_fGlVol  := LIMIT(DL_SDD_ZERO, _fGlVol, DL_SDD_VOL_MAX);

(*--- 段 4｜意图计算二：扣除熔融物自身体积得注水量 ---*)
_fSmVol := fSmeltMass / DL_SDD_RHO_SM;      // 分母常量 2.0
_fWater := _fGlVol - _fSmVol;
IF _fWater < DL_SDD_ZERO THEN _fWater := DL_SDD_ZERO; END_IF   // 碱浓已达标时不注水
_fWater := LIMIT(DL_SDD_ZERO, _fWater, DL_SDD_VOL_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fMassKg <> _fMassKg) OR ((_fMassKg - _fMassKg) <> (_fMassKg - _fMassKg)) THEN _bMid := FALSE; END_IF
IF (_fAlkKg <> _fAlkKg) OR ((_fAlkKg - _fAlkKg) <> (_fAlkKg - _fAlkKg)) THEN _bMid := FALSE; END_IF
IF (_fGlVol <> _fGlVol) OR ((_fGlVol - _fGlVol) <> (_fGlVol - _fGlVol)) THEN _bMid := FALSE; END_IF
IF (_fSmVol <> _fSmVol) OR ((_fSmVol - _fSmVol) <> (_fSmVol - _fSmVol)) THEN _bMid := FALSE; END_IF
IF (_fWater <> _fWater) OR ((_fWater - _fWater) <> (_fWater - _fWater)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fWater <> _fWater) OR ((_fWater - _fWater) <> (_fWater - _fWater)) THEN _bOut := FALSE; END_IF
IF (_fGlVol <> _fGlVol) OR ((_fGlVol - _fGlVol) <> (_fGlVol - _fGlVol)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fWaterAdd       := LIMIT(DL_SDD_ZERO, _fWater, DL_SDD_VOL_MAX);    // 注水量限幅下发
    fGreenLiquorVol := LIMIT(DL_SDD_ZERO, _fGlVol, DL_SDD_VOL_MAX);    // 绿液体积限幅下发
    bValid          := TRUE;                                          // 本拍结果可信
    FC_DL_SmeltDissolvingDilutionCalc := TRUE;                        // 返回值同步置 TRUE
ELSE
    fWaterAdd       := 0.0;   // 故障安全值：不注水，防爆鸣 [m3] / Fail-safe no water
    fGreenLiquorVol := 0.0;   // 故障安全值：体积报零 [m3] / Fail-safe zero
    bValid          := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_SmeltDissolvingDilutionCalc := FALSE;                       // 返回值同步置 FALSE
END_IF;
END_FUNCTION
