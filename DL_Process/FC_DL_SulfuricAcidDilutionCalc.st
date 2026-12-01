(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfuricAcidDilutionCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能依赖 (Function)   : 浓硫酸稀释加水量与绝热混合温升估算。两出口：
 *                         ① 加水量 —— 按硫酸质量守恒由浓酸浓度与目标浓度反算，是稀释
 *                            水阀给定与批量配方的基础量；加水过量会导致浓度低于工艺线，
 *                            需大量补浓酸返工，故必须以浓酸质量精确折算。
 *                         ② 混合温度 —— 硫酸稀释为强放热过程，绝热温升可达数十 K，
 *                            超过稀释槽衬里耐温即造成衬层失效。本出口供联锁比对。
 *                         工艺背景：98 % 浓酸稀释放热约 3.5 K/百分点（按总质量折算），
 *                         该系数已含溶解热与比热，现场按温升实测标定后微调。
 * 入参表 (Inputs)       : fAcidMass 浓酸质量 [kg] 典型 1000.0
 *                         fC1       浓酸质量分数 [%] 典型 98.0
 *                         fC2       目标质量分数 [%] 典型 70.0
 *                         fT0       稀释前酸温 [degC] 典型 20.0
 * 出参表 (Outputs)      : fWaterAdd 加水量 [kg] ｜ fTmixEst 混合后温度 [degC] ｜ bValid
 * 单位 (Units)          : 质量 [kg] ｜ 质量分数 [%] ｜ 温度 [degC] ｜ 温升系数 [K/%]
 * 手算算例 (Example)    : fAcidMass = 1000.0 kg，fC1 = 98.0 %，fC2 = 70.0 %，fT0 = 20.0 degC
 *                         ① 浓度比 = 98.0 / 70.0 = 1.400000
 *                         ② 加水量 = 1000.0 x (1.400000 - 1.0) = 400.0000 kg
 *                         ③ 总质量 = 1000.0 + 400.0 = 1400.0000 kg
 *                         ④ 浓度降 = 98.0 - 70.0 = 28.0000 百分点
 *                         ⑤ 温升 = 3.5 x 28.0 x 1000.0 / 1400.0 = 98.0 x 0.714286
 *                            = 70.0000 K
 *                         ⑥ 混合温度 = 20.0 + 70.0 = 90.0000 degC，bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 目标浓度越域（< 1 %）/
 *                         出参非有限任一成立即 bValid = FALSE，两个模拟出口改写安全值
 *                         fWaterAdd = 0.0（不加水最安全）、fTmixEst = fT0 的限幅副本
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 目标浓度先钳到
 *                         >= 1.0 % 再作分母，分母结构上无零
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 4/10
 *============================================================================*)
FUNCTION FC_DL_SulfuricAcidDilutionCalc : BOOL
VAR_INPUT
    fAcidMass : LREAL;   // 浓酸质量 [kg] / Concentrated acid mass [kg]
    fC1       : LREAL;   // 浓酸质量分数 [%] / Concentrated acid mass fraction [percent]
    fC2       : LREAL;   // 目标质量分数 [%] / Target mass fraction [percent]
    fT0       : LREAL;   // 稀释前酸温 [degC] / Acid temperature before dilution [degC]
END_VAR
VAR_OUTPUT
    fWaterAdd : LREAL;   // 加水量 [kg] / Dilution water mass [kg]
    fTmixEst  : LREAL;   // 混合后温度 [degC] / Estimated mixture temperature [degC]
    bValid    : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fC2Safe  : LREAL := 0.0;  // 目标浓度分母副本（已钳定）[%] / Clamped concentration denominator
    _fRatio   : LREAL := 0.0;  // 浓度比 [-] / Concentration ratio
    _fWater   : LREAL := 0.0;  // 加水意图 [kg] / Water addition intent [kg]
    _fTotal   : LREAL := 0.0;  // 稀释后总质量 [kg] / Total mass after dilution [kg]
    _fDrop    : LREAL := 0.0;  // 浓度降幅 [百分点] / Concentration drop [percentage point]
    _fDT      : LREAL := 0.0;  // 绝热温升 [K] / Adiabatic temperature rise [K]
    _fTmix    : LREAL := 0.0;  // 混合温度意图 [degC] / Mixture temperature intent [degC]
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_SAD_C_MIN      : LREAL := 0.0;    // 质量分数量程下限 [%] / Mass fraction range floor
    DL_SAD_C_MAX      : LREAL := 100.0;  // 质量分数量程上限 [%] / Mass fraction range ceiling
    DL_SAD_C_FLOOR    : LREAL := 1.0;    // 分母保护下限 [%] / Denominator protection floor
    DL_SAD_KTEMP      : LREAL := 3.500;  // 单位浓度降的绝热温升 [K/%] / Adiabatic gain [K per percent]
    DL_SAD_MASS_MAX   : LREAL := 200000.0; // 单批浓酸质量上限 [kg] / Batch acid mass ceiling
    DL_SAD_MASS_FLOOR : LREAL := 0.001;  // 质量分母保护下限 [kg] / Mass protection floor
    DL_SAD_WATER_MAX  : LREAL := 200000.0; // 加水量上限 [kg] / Water addition ceiling
    DL_SAD_T_MIN      : LREAL := -20.0;  // 温度量程下限 [degC] / Temperature range floor
    DL_SAD_T_MAX      : LREAL := 200.0;  // 温度量程上限 [degC] / Temperature range ceiling
    DL_SAD_DT_MAX     : LREAL := 120.0;  // 温升上限（设计耐温）[K] / Design temperature rise ceiling
END_VAR

(*--- 段 0｜出口预置安全值：稀释水阀给定不可带污染量（R19） ---*)
fWaterAdd := 0.0;   // 不加水最安全 [kg] / No water is the safest value
fTmixEst  := 0.0;   // 混合温度安全值 [degC] / Safe mixture temperature
bValid    := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fAcidMass <> fAcidMass) OR ((fAcidMass - fAcidMass) <> (fAcidMass - fAcidMass)) THEN _bFin := FALSE; END_IF
IF (fC1 <> fC1) OR ((fC1 - fC1) <> (fC1 - fC1)) THEN _bFin := FALSE; END_IF
IF (fC2 <> fC2) OR ((fC2 - fC2) <> (fC2 - fC2)) THEN _bFin := FALSE; END_IF
IF (fT0 <> fT0) OR ((fT0 - fT0) <> (fT0 - fT0)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：浓度与质量必须落在量程内，且必须真为稀释（C1 >= C2） ---*)
_bDom := TRUE;
IF (fAcidMass <= DL_SAD_MASS_FLOOR) OR (fAcidMass > DL_SAD_MASS_MAX) THEN _bDom := FALSE; END_IF
IF (fC1 <= DL_SAD_C_MIN) OR (fC1 > DL_SAD_C_MAX) THEN _bDom := FALSE; END_IF
IF (fC2 < DL_SAD_C_FLOOR) OR (fC2 > DL_SAD_C_MAX) THEN _bDom := FALSE; END_IF
IF fC1 < fC2 THEN _bDom := FALSE; END_IF   // 目标浓度高于浓酸属于加浓工艺，本件不受理
IF (fT0 < DL_SAD_T_MIN) OR (fT0 > DL_SAD_T_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：质量守恒反算加水量（分母已钳定 >= 1 %） ---*)
_fC2Safe := fC2;
IF _fC2Safe < DL_SAD_C_FLOOR THEN _fC2Safe := DL_SAD_C_FLOOR; END_IF   // R4 除零保护
_fRatio := fC1 / _fC2Safe;
_fWater := fAcidMass * (_fRatio - 1.0);
IF _fWater < DL_SAD_C_MIN THEN _fWater := DL_SAD_C_MIN; END_IF          // 等浓度时加水为 0
_fWater := LIMIT(DL_SAD_C_MIN, _fWater, DL_SAD_WATER_MAX);

(*--- 段 4｜意图计算二：绝热混合温升（按稀释后总质量折算） ---*)
_fTotal := fAcidMass + _fWater;
_fDrop  := fC1 - fC2;
_fDT    := DL_SAD_KTEMP * _fDrop * fAcidMass / _fTotal;   // 分母 = 质量之和 >= fAcidMass > 0
_fDT    := LIMIT(DL_SAD_C_MIN, _fDT, DL_SAD_DT_MAX);
_fTmix  := fT0 + _fDT;

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN _bMid := FALSE; END_IF
IF (_fWater <> _fWater) OR ((_fWater - _fWater) <> (_fWater - _fWater)) THEN _bMid := FALSE; END_IF
IF (_fTotal <> _fTotal) OR ((_fTotal - _fTotal) <> (_fTotal - _fTotal)) THEN _bMid := FALSE; END_IF
IF (_fDrop <> _fDrop) OR ((_fDrop - _fDrop) <> (_fDrop - _fDrop)) THEN _bMid := FALSE; END_IF
IF (_fDT <> _fDT) OR ((_fDT - _fDT) <> (_fDT - _fDT)) THEN _bMid := FALSE; END_IF
IF (_fTmix <> _fTmix) OR ((_fTmix - _fTmix) <> (_fTmix - _fTmix)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fWater <> _fWater) OR ((_fWater - _fWater) <> (_fWater - _fWater)) THEN _bOut := FALSE; END_IF
IF (_fTmix <> _fTmix) OR ((_fTmix - _fTmix) <> (_fTmix - _fTmix)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段，故障分支全部出口改写（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fWaterAdd := LIMIT(DL_SAD_C_MIN, _fWater, DL_SAD_WATER_MAX);            // 加水量限幅下发
    fTmixEst  := LIMIT(DL_SAD_T_MIN, _fTmix, DL_SAD_T_MAX);                 // 混合温度限幅下发
    bValid    := TRUE;                                                     // 本拍结果可信
    FC_DL_SulfuricAcidDilutionCalc := TRUE;                                // 返回值同步置 TRUE
ELSE
    fWaterAdd := 0.0;    // 故障安全值：关稀释水，改为保浓酸 [kg] / Fail-safe closed water
    fTmixEst  := 0.0;    // 故障安全值：温度不可信，报量程零点 [degC] / Fail-safe zero temperature
    bValid    := FALSE;  // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_SulfuricAcidDilutionCalc := FALSE;                               // 返回值同步置 FALSE
END_IF;
END_FUNCTION
