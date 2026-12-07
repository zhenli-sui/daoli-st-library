(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlackLiquorSolidsCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 黑液固形物浓度核算（密度 - 温度 - 碱比三重补偿）。单出口：
 *                         固形物浓度是碱回收炉热平衡与蒸发站出效浓度的核心量，密度计读
 *                         数经温度折算到 15 degC 基准后按线性斜率算浓度，再扣除残碱对密度
 *                         的抬升（同一固形物下碱比越高密度越大，不扣会系统性高读 1 ~ 3 %）。
 * 入参表 (Inputs)       : fDensity     工况温度下黑液密度 [kg/m3] 典型 1250.0
 *                         fLiquorTemp  黑液温度 [degC] 典型 15.0
 *                         fAlkaliRatio 残碱比（以 Na2O 计）[%] 典型 20.0
 * 出参表 (Outputs)      : fSolidsPct 固形物浓度 [%] ｜ bValid 结果可信 [-]
 * 单位 (Units)          : 密度 [kg/m3] ｜ 温度 [degC] ｜ 碱比 [%] ｜ 浓度 [%]
 *                         温度补偿系数 [kg/(m3·K)] ｜ 浓度斜率 [%/(kg/m3)]
 * 手算算例 (Example)    : fDensity = 1250.0 kg/m3，fLiquorTemp = 15.0 degC，fAlkaliRatio = 20.0 %
 *                         ① 15 degC 基准密度 = 1250.0 + 0.45 x (15.0 - 15.0) = 1250.0000
 *                         ② 密度项 = 0.1000 x 1250.0 - 75.0 = 125.0 - 75.0 = 50.0000 %
 *                         ③ 碱比补偿 = 0.25 x (20.0 - 20.0) = 0.0000 %
 *                         ④ 固形物 = 50.0000 - 0.0000 = 50.0000 %
 *                         ⑤ 另一算例 fLiquorTemp = 80.0 degC：基准密度 = 1250.0 + 0.45 x 65.0
 *                            = 1279.2500 → 固形物 = 127.925 - 75.0 = 52.9250 %
 *                         ⑥ bValid = TRUE
 *                         （标定依据：1250 kg/m3 对应 50 %、1450 kg/m3 对应 70 %，
 *                          斜率 (70-50)/(1450-1250) = 0.1000，截距 50 - 0.1 x 1250 = -75.0）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 密度与温度越域 / 15 degC 折算
 *                         密度与密度项复核越域 / 出口非有限，任一成立即 bValid = FALSE，
 *                         fSolidsPct 改写安全值 0.0（浓度报零，蒸发站按最低出效保守运行）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 1 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 无除零风险（无除法），
 *                         R24 判据取原始入参与折算值本身，先判后夹，不夹量程再判超量程，
 *                         出口对 [0, 100] 双向钳位
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 32/40
 *============================================================================*)
FUNCTION FC_DL_BlackLiquorSolidsCalc : BOOL
VAR_INPUT
    fDensity     : LREAL;   // 工况温度下黑液密度 [kg/m3] / Black liquor density at service temperature
    fLiquorTemp  : LREAL;   // 黑液温度 [degC] / Black liquor temperature [degC]
    fAlkaliRatio : LREAL;   // 残碱比（以 Na2O 计）[%] / Residual alkali ratio [percent]
END_VAR
VAR_OUTPUT
    fSolidsPct : LREAL;   // 固形物浓度 [%] / Dry solids content [percent]
    bValid     : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fRho15  : LREAL := 0.0;   // 15 degC 基准密度 [kg/m3] / Density referred to 15 degC
    _fDen    : LREAL := 0.0;   // 密度折算项 [%] / Density contribution [percent]
    _fAlk    : LREAL := 0.0;   // 碱比补偿项 [%] / Alkali compensation [percent]
    _fSolids : LREAL := 0.0;   // 固形物意图 [%] / Solids intent [percent]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_BLS_T_REF    : LREAL := 15.0;    // 密度基准温度 [degC] / Density reference temperature
    DL_BLS_T_COEF   : LREAL := 0.45;    // 温度补偿系数 [kg/(m3·K)] / Temperature coefficient
    DL_BLS_SLOPE    : LREAL := 0.1000;  // 浓度斜率 [%/(kg/m3)] / Solids slope
    DL_BLS_OFFSET   : LREAL := 75.0;    // 浓度截距 [%] / Solids intercept
    DL_BLS_ALK_K    : LREAL := 0.25;    // 碱比补偿系数 [%/1%] / Alkali compensation gain
    DL_BLS_ALK_REF  : LREAL := 20.0;    // 碱比基准 [%] / Alkali reference [percent]
    DL_BLS_RHO_MIN  : LREAL := 950.0;   // 密度量程下限 [kg/m3] / Density range floor
    DL_BLS_RHO_MAX  : LREAL := 1700.0;  // 密度量程上限 [kg/m3] / Density range ceiling
    DL_BLS_T_MIN    : LREAL := 5.0;     // 温度量程下限 [degC] / Temperature range floor
    DL_BLS_T_MAX    : LREAL := 130.0;   // 温度量程上限 [degC] / Temperature range ceiling
    DL_BLS_ALK_MIN  : LREAL := 0.0;     // 碱比量程下限 [%] / Alkali ratio floor
    DL_BLS_ALK_MAX  : LREAL := 60.0;    // 碱比量程上限 [%] / Alkali ratio ceiling
    DL_BLS_OUT_MAX  : LREAL := 100.0;   // 浓度量程上限 [%] / Solids ceiling
    DL_BLS_ZERO     : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：浓度不得以污染值参与蒸发站与炉膛热平衡（R19） ---*)
fSolidsPct := 0.0;   // 浓度安全值 [%] / Safe solids content
bValid     := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fDensity <> fDensity) OR ((fDensity - fDensity) <> (fDensity - fDensity)) THEN _bFin := FALSE; END_IF
IF (fLiquorTemp <> fLiquorTemp) OR ((fLiquorTemp - fLiquorTemp) <> (fLiquorTemp - fLiquorTemp)) THEN _bFin := FALSE; END_IF
IF (fAlkaliRatio <> fAlkaliRatio) OR ((fAlkaliRatio - fAlkaliRatio) <> (fAlkaliRatio - fAlkaliRatio)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：密度、温度、碱比必须落量程 ---*)
_bDom := TRUE;
IF (fDensity < DL_BLS_RHO_MIN) OR (fDensity > DL_BLS_RHO_MAX) THEN _bDom := FALSE; END_IF
IF (fLiquorTemp < DL_BLS_T_MIN) OR (fLiquorTemp > DL_BLS_T_MAX) THEN _bDom := FALSE; END_IF
IF (fAlkaliRatio < DL_BLS_ALK_MIN) OR (fAlkaliRatio > DL_BLS_ALK_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算：温度折算 -> 密度项 -> 碱比补偿，全部算完再裁决（R22） ---*)
_fRho15  := fDensity + DL_BLS_T_COEF * (fLiquorTemp - DL_BLS_T_REF);
_fDen    := DL_BLS_SLOPE * _fRho15 - DL_BLS_OFFSET;
_fAlk    := DL_BLS_ALK_K * (fAlkaliRatio - DL_BLS_ALK_REF);
_fSolids := _fDen - _fAlk;
_fSolids := LIMIT(DL_BLS_ZERO, _fSolids, DL_BLS_OUT_MAX);

(*--- 段 3b｜折算值复核：15 degC 基准密度与密度项折算后必须仍落物理量程（R24） ---*)
IF (_fRho15 < DL_BLS_RHO_MIN) OR (_fRho15 > DL_BLS_RHO_MAX) THEN _bDom := FALSE; END_IF
IF (_fDen < DL_BLS_ZERO) OR (_fDen > DL_BLS_OUT_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 4｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fRho15 <> _fRho15) OR ((_fRho15 - _fRho15) <> (_fRho15 - _fRho15)) THEN _bMid := FALSE; END_IF
IF (_fDen <> _fDen) OR ((_fDen - _fDen) <> (_fDen - _fDen)) THEN _bMid := FALSE; END_IF
IF (_fAlk <> _fAlk) OR ((_fAlk - _fAlk) <> (_fAlk - _fAlk)) THEN _bMid := FALSE; END_IF
IF (_fSolids <> _fSolids) OR ((_fSolids - _fSolids) <> (_fSolids - _fSolids)) THEN _bMid := FALSE; END_IF

(*--- 段 5｜出口量非有限闸：唯一模拟出口双判（R19） ---*)
_bOut := TRUE;
IF (_fSolids <> _fSolids) OR ((_fSolids - _fSolids) <> (_fSolids - _fSolids)) THEN _bOut := FALSE; END_IF

(*--- 段 6｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fSolidsPct := LIMIT(DL_BLS_ZERO, _fSolids, DL_BLS_OUT_MAX);   // 浓度限幅下发
    bValid     := TRUE;                                          // 本拍结果可信
    FC_DL_BlackLiquorSolidsCalc := TRUE;                         // 返回值同步置 TRUE
ELSE
    fSolidsPct := 0.0;   // 故障安全值：浓度报零，出效按最低值保守运行 [%] / Fail-safe zero
    bValid     := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_BlackLiquorSolidsCalc := FALSE;                        // 返回值同步置 FALSE
END_IF;
END_FUNCTION
