(*
  FC_DL_StarchLiquefactionDeCalc — 液化 DE 值由还原糖与干物反算，含样品温度与喷射温降双重修正
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：还原糖 12.50 %(w/w)，干物 32.00 %(w/w)，样品温度 25.0 ℃，喷射温降 5.0 ℃
                → 基准 DE = 12.50 / 32.00 * 100 = 39.06 %
                → 温度修正系数 = 1 + 0.0025*(25.0-20.0) = 1.0125 → 39.55 %
                → 温降修正系数 = 1 + 0.005*(5.0-3.0) = 1.0100 → 39.94 %
  量纲说明：DE 为「还原糖占干物质量百分比 ×100」，无量纲百分数；温降基准取 3.0 ℃（喷射闪蒸常态）
*)
FUNCTION FC_DL_StarchLiquefactionDeCalc : REAL
VAR_INPUT
    fReducingSugar : REAL := 12.5;   // 还原糖（以葡萄糖计）[% w/w] / Reducing sugar as glucose
    fDrySolid      : REAL := 32.0;   // 干物含量 [% w/w] / Dry solids
    fSampleTemp    : REAL := 25.0;   // 滴定样品温度 [℃] / Sample temperature
    fJetDrop       : REAL := 5.0;    // 喷射液化实际温降 [℃] / Jet cooker temperature drop
END_VAR
VAR_OUTPUT
    fDeRaw   : REAL;                 // 未修正 DE [%] / Uncorrected DE
    fDeCorr  : REAL;                 // 双修正后 DE [%] / Corrected DE
    fKTemp   : REAL;                 // 温度修正系数 [-] / Temperature correction factor
    fKDrop   : REAL;                 // 温降修正系数 [-] / Drop correction factor
    bValid   : BOOL;                 // 结果有效 [-] / Result valid
    bFault   : BOOL;                 // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                  // 故障累积位 [-] / Fault accumulator
    _fRaw   : REAL;                  // 基准 DE 中间量 [%] / Raw DE intermediate
    _fKt    : REAL;                  // 温度系数中间量 [-] / Temperature factor intermediate
    _fKd    : REAL;                  // 温降系数中间量 [-] / Drop factor intermediate
    _fCorr  : REAL;                  // 修正 DE 中间量 [%] / Corrected DE intermediate
END_VAR
VAR CONSTANT
    SLD_PCT_BASE  : REAL := 100.0;   // 百分比基数 [%] / Percent base
    SLD_T_REF     : REAL := 20.0;    // 温度基准 [℃] / Reference temperature
    SLD_T_K       : REAL := 0.0025;  // 温度修正系数 [1/℃] / Temperature coefficient
    SLD_DROP_REF  : REAL := 3.0;     // 喷射温降基准 [℃] / Reference drop
    SLD_DROP_K    : REAL := 0.005;   // 温降修正系数 [1/℃] / Drop coefficient
    SLD_DE_MAX    : REAL := 100.0;   // DE 可表上限 [%] / DE ceiling
    SLD_EPS       : REAL := 1.0E-6;  // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fDeRaw := 0.0;                                      // 基准 DE 出口安全初值 [%] / Safe raw DE
fDeCorr := 0.0;                                     // 修正 DE 出口安全初值 [%] / Safe corrected DE
fKTemp := 1.0;                                      // 温度系数安全初值（中性）[-] / Neutral factor
fKDrop := 1.0;                                      // 温降系数安全初值（中性）[-] / Neutral factor
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fRaw := 0.0;                                       // 中间量清零 [%] / Clear raw DE
_fKt := 1.0;                                        // 中间量中性 [-] / Neutral temperature factor
_fKd := 1.0;                                        // 中间量中性 [-] / Neutral drop factor
_fCorr := 0.0;                                      // 中间量清零 [%] / Clear corrected DE

(* 段 2：非有限闸 —— 入参集合（R19 第一集，含换算量入参） *)
IF (fReducingSugar <> fReducingSugar) OR ((fReducingSugar - fReducingSugar) <> (fReducingSugar - fReducingSugar)) THEN
    _bFault := TRUE;                                // 还原糖非有限 / Non-finite reducing sugar
END_IF
IF (fDrySolid <> fDrySolid) OR ((fDrySolid - fDrySolid) <> (fDrySolid - fDrySolid)) THEN
    _bFault := TRUE;                                // 干物非有限 / Non-finite dry solids
END_IF
IF (fSampleTemp <> fSampleTemp) OR ((fSampleTemp - fSampleTemp) <> (fSampleTemp - fSampleTemp)) THEN
    _bFault := TRUE;                                // 样品温度非有限 / Non-finite sample temperature
END_IF
IF (fJetDrop <> fJetDrop) OR ((fJetDrop - fJetDrop) <> (fJetDrop - fJetDrop)) THEN
    _bFault := TRUE;                                // 喷射温降非有限 / Non-finite jet drop
END_IF

(* 段 3：域闸 —— 干物正域与工艺区间（干物为分母） *)
IF (fDrySolid <= SLD_EPS) OR (fDrySolid > SLD_PCT_BASE) THEN
    _bFault := TRUE;                                // 干物须在 (0, 100]，否则 DE 除式失效 / Dry solids out of range
END_IF
IF (fReducingSugar < 0.0) OR (fReducingSugar > SLD_PCT_BASE) THEN
    _bFault := TRUE;                                // 还原糖越域 / Reducing sugar out of range
END_IF
IF (fSampleTemp < 0.0) OR (fSampleTemp > 100.0) THEN
    _bFault := TRUE;                                // 温度越域（滴定室温区间） / Temperature out of range
END_IF
IF (fJetDrop < 0.0) OR (fJetDrop > 30.0) THEN
    _bFault := TRUE;                                // 温降越域（喷射闪蒸可置信区间） / Drop out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fRaw := fReducingSugar / fDrySolid * SLD_PCT_BASE;                       // 基准 DE [%] / Raw DE
    _fKt := 1.0 + SLD_T_K * (fSampleTemp - SLD_T_REF);                        // 温度修正系数 [-] / Temperature factor
    _fKd := 1.0 + SLD_DROP_K * (fJetDrop - SLD_DROP_REF);                     // 温降修正系数 [-] / Drop factor
    _fCorr := _fRaw * _fKt * _fKd;                                            // 双修正 DE [%] / Corrected DE
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fRaw <> _fRaw) OR ((_fRaw - _fRaw) <> (_fRaw - _fRaw)) THEN
    _bFault := TRUE;                                // 基准 DE 非有限 / Non-finite raw DE
END_IF
IF (_fKt <> _fKt) OR ((_fKt - _fKt) <> (_fKt - _fKt)) THEN
    _bFault := TRUE;                                // 温度系数非有限 / Non-finite temperature factor
END_IF
IF (_fKd <> _fKd) OR ((_fKd - _fKd) <> (_fKd - _fKd)) THEN
    _bFault := TRUE;                                // 温降系数非有限 / Non-finite drop factor
END_IF
IF (_fCorr <> _fCorr) OR ((_fCorr - _fCorr) <> (_fCorr - _fCorr)) THEN
    _bFault := TRUE;                                // 修正 DE 非有限 / Non-finite corrected DE
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fDeRaw := 0.0;                                  // 安全侧：基准 DE 改写字面量 / Safe literal
    fDeCorr := 0.0;                                 // 安全侧：修正 DE 改写字面量 / Safe literal
    fKTemp := 1.0;                                  // 安全侧：温度系数回中性 / Neutral literal
    fKDrop := 1.0;                                  // 安全侧：温降系数回中性 / Neutral literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fDeRaw := _fRaw;                                // 基准 DE 出口 [%] / Raw DE outlet
    fDeCorr := _fCorr;                              // 修正 DE 出口 [%] / Corrected DE outlet
    fKTemp := _fKt;                                 // 温度系数出口 [-] / Temperature factor outlet
    fKDrop := _fKd;                                 // 温降系数出口 [-] / Drop factor outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_StarchLiquefactionDeCalc := fDeCorr;          // 返回值取双修正 DE / Return corrected DE
END_FUNCTION
