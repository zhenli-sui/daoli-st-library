(*
  FC_DL_SaccharificationSugarBalanceCalc — 糖化段糖分平衡与理论收率换算（DX/DP2/DP3 组分加权）
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：DX 95.0 %、DP2 3.0 %、DP3 2.0 %（占总糖），淀粉投料 1000 kg，干物 98.0 %
                → 加权 DE = 95.0*1.0 + 3.0*0.5 + 2.0*0.3333 = 95.0 + 1.5 + 0.667 = 97.167 %
                → 淀粉净干物 = 1000*0.98 = 980.0 kg
                → 理论葡萄糖 = 980.0 * (180/162) * 0.97167 = 980.0*1.11111*0.97167 = 1058.0 kg
  量纲说明：DX 为单糖 DE 权重 1.0，DP2 权重 0.5，DP3 权重 1/3；180/162 为淀粉水解化学计量比
*)
FUNCTION FC_DL_SaccharificationSugarBalanceCalc : REAL
VAR_INPUT
    fDxPct        : REAL := 95.0;    // DX（葡萄糖）占总糖 [%] / Dextrose fraction
    fDp2Pct       : REAL := 3.0;     // DP2（二糖）占总糖 [%] / Disaccharide fraction
    fDp3Pct       : REAL := 2.0;     // DP3（三糖）占总糖 [%] / Trisaccharide fraction
    fStarchKg     : REAL := 1000.0;  // 淀粉投料量（商品基）[kg] / Starch charge
    fDrySolidPct  : REAL := 98.0;    // 淀粉干物含量 [%] / Starch dry solids
END_VAR
VAR_OUTPUT
    fDeWeighted   : REAL;            // 组分加权 DE [%] / Weighted DE
    fStarchDryKg  : REAL;            // 淀粉净干物 [kg] / Net starch dry matter
    fGlucoseTheoryKg : REAL;         // 理论葡萄糖收量 [kg] / Theoretical glucose yield
    fYieldPct     : REAL;            // 对商品淀粉的理论收率 [%] / Yield on as-received starch
    bValid        : BOOL;            // 结果有效 [-] / Result valid
    bFault        : BOOL;            // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                  // 故障累积位 [-] / Fault accumulator
    _fDe    : REAL;                  // 加权 DE 中间量 [%] / Weighted DE intermediate
    _fDry   : REAL;                  // 净干物中间量 [kg] / Net dry matter intermediate
    _fGlu   : REAL;                  // 理论葡萄糖中间量 [kg] / Glucose intermediate
    _fYld   : REAL;                  // 收率中间量 [%] / Yield intermediate
END_VAR
VAR CONSTANT
    SSB2_PCT_BASE  : REAL := 100.0;   // 百分比基数 [%] / Percent base
    SSB2_W_DP2     : REAL := 0.5;     // DP2 的 DE 权重 [-] / DP2 weight
    SSB2_W_DP3     : REAL := 0.333333; // DP3 的 DE 权重 [-] / DP3 weight
    SSB2_STOICH    : REAL := 1.111111; // 淀粉到葡萄糖计量比 180/162 [-] / Stoichiometric ratio
    SSB2_SUM_MAX   : REAL := 100.5;   // 三组分合计上限（含分析容差）[%] / Component sum ceiling
    SSB2_EPS       : REAL := 1.0E-6;  // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fDeWeighted := 0.0;                                 // 加权 DE 出口安全初值 [%] / Safe weighted DE
fStarchDryKg := 0.0;                                // 净干物出口安全初值 [kg] / Safe dry matter
fGlucoseTheoryKg := 0.0;                            // 理论葡萄糖出口安全初值 [kg] / Safe glucose
fYieldPct := 0.0;                                   // 收率出口安全初值 [%] / Safe yield
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fDe := 0.0;                                        // 中间量清零 [%] / Clear weighted DE
_fDry := 0.0;                                       // 中间量清零 [kg] / Clear dry matter
_fGlu := 0.0;                                       // 中间量清零 [kg] / Clear glucose
_fYld := 0.0;                                       // 中间量清零 [%] / Clear yield

(* 段 2：非有限闸 —— 五个实数入参（R19 第一集） *)
IF (fDxPct <> fDxPct) OR ((fDxPct - fDxPct) <> (fDxPct - fDxPct)) THEN
    _bFault := TRUE;                                // DX 非有限 / Non-finite DX
END_IF
IF (fDp2Pct <> fDp2Pct) OR ((fDp2Pct - fDp2Pct) <> (fDp2Pct - fDp2Pct)) THEN
    _bFault := TRUE;                                // DP2 非有限 / Non-finite DP2
END_IF
IF (fDp3Pct <> fDp3Pct) OR ((fDp3Pct - fDp3Pct) <> (fDp3Pct - fDp3Pct)) THEN
    _bFault := TRUE;                                // DP3 非有限 / Non-finite DP3
END_IF
IF (fStarchKg <> fStarchKg) OR ((fStarchKg - fStarchKg) <> (fStarchKg - fStarchKg)) THEN
    _bFault := TRUE;                                // 投料量非有限 / Non-finite starch charge
END_IF
IF (fDrySolidPct <> fDrySolidPct) OR ((fDrySolidPct - fDrySolidPct) <> (fDrySolidPct - fDrySolidPct)) THEN
    _bFault := TRUE;                                // 干物非有限 / Non-finite dry solids
END_IF

(* 段 3：域闸 —— 组分非负、合计不超容差上限、投料与干物正域 *)
IF (fDxPct < 0.0) OR (fDp2Pct < 0.0) OR (fDp3Pct < 0.0) THEN
    _bFault := TRUE;                                // 组分负值 / Negative component
END_IF
IF (fStarchKg <= SSB2_EPS) THEN
    _bFault := TRUE;                                // 投料量非正 / Non-positive charge
END_IF
IF (fDrySolidPct <= SSB2_EPS) OR (fDrySolidPct > SSB2_PCT_BASE) THEN
    _bFault := TRUE;                                // 干物须在 (0, 100] / Dry solids out of range
END_IF
IF (fDxPct + fDp2Pct + fDp3Pct) > SSB2_SUM_MAX THEN
    _bFault := TRUE;                                // 三组分合计超出分析容差 / Component sum beyond tolerance
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fDe := fDxPct + fDp2Pct * SSB2_W_DP2 + fDp3Pct * SSB2_W_DP3;                       // 加权 DE [%] / Weighted DE
    _fDry := fStarchKg * fDrySolidPct / SSB2_PCT_BASE;                                   // 净干物 [kg] / Net dry matter
    _fGlu := _fDry * SSB2_STOICH * (_fDe / SSB2_PCT_BASE);                               // 理论葡萄糖 [kg] / Glucose
    _fYld := _fGlu / fStarchKg * SSB2_PCT_BASE;                                          // 对商品淀粉收率 [%] / Yield
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fDe <> _fDe) OR ((_fDe - _fDe) <> (_fDe - _fDe)) THEN
    _bFault := TRUE;                                // 加权 DE 非有限 / Non-finite weighted DE
END_IF
IF (_fDry <> _fDry) OR ((_fDry - _fDry) <> (_fDry - _fDry)) THEN
    _bFault := TRUE;                                // 净干物非有限 / Non-finite dry matter
END_IF
IF (_fGlu <> _fGlu) OR ((_fGlu - _fGlu) <> (_fGlu - _fGlu)) THEN
    _bFault := TRUE;                                // 葡萄糖收量非有限 / Non-finite glucose
END_IF
IF (_fYld <> _fYld) OR ((_fYld - _fYld) <> (_fYld - _fYld)) THEN
    _bFault := TRUE;                                // 收率非有限 / Non-finite yield
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fDeWeighted := 0.0;                             // 安全侧：加权 DE 改写字面量 / Safe literal
    fStarchDryKg := 0.0;                            // 安全侧：净干物改写字面量 / Safe literal
    fGlucoseTheoryKg := 0.0;                        // 安全侧：葡萄糖收量改写字面量 / Safe literal
    fYieldPct := 0.0;                               // 安全侧：收率改写字面量 / Safe literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fDeWeighted := _fDe;                            // 加权 DE 出口 [%] / Weighted DE outlet
    fStarchDryKg := _fDry;                          // 净干物出口 [kg] / Dry matter outlet
    fGlucoseTheoryKg := _fGlu;                      // 理论葡萄糖出口 [kg] / Glucose outlet
    fYieldPct := _fYld;                             // 收率出口 [%] / Yield outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_SaccharificationSugarBalanceCalc := fGlucoseTheoryKg;   // 返回值取理论葡萄糖收量 / Return glucose
END_FUNCTION
