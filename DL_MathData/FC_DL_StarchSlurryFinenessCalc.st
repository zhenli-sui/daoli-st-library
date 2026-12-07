(*
  FC_DL_StarchSlurryFinenessCalc — 淀粉乳细度（200 目通过率）与双筛筛余加权统计
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：样品 100.0 g（湿基），100 目筛余 2.0 g，200 目筛余 12.5 g
                → 200 目通过量 = 100.0 - 2.0 - 12.5 = 85.5 g
                → 200 目通过率 = 85.5/100.0*100 = 85.50 %
                → 加权筛余率 = (2.0*1.0 + 12.5*1.0)/100.0*100 = 14.50 %
  量纲说明：通过率与筛余率均为质量百分数；加权筛余权重按筛孔序位取 W100=1.0、W200=1.0（等权，工艺标定）
*)
FUNCTION FC_DL_StarchSlurryFinenessCalc : REAL
VAR_INPUT
    fMassTotal  : REAL := 100.0;   // 样品总质量（湿基）[g] / Total sample mass
    fRetain100  : REAL := 2.0;     // 100 目筛余质量 [g] / Retained on 100 mesh
    fRetain200  : REAL := 12.5;    // 200 目筛余质量 [g] / Retained on 200 mesh
    fWaterPct   : REAL := 45.0;    // 样品含水率（仅记录，不改通过率口径）[%] / Moisture, record only
END_VAR
VAR_OUTPUT
    fPass200Pct : REAL;            // 200 目通过率 [%] / Pass rate through 200 mesh
    fRetainPct  : REAL;            // 加权筛余率 [%] / Weighted retention rate
    fPassGram   : REAL;            // 200 目通过质量 [g] / Passing mass
    bValid      : BOOL;            // 结果有效 [-] / Result valid
    bFault      : BOOL;            // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                // 故障累积位 [-] / Fault accumulator
    _fPassG : REAL;                // 通过质量中间量 [g] / Passing mass intermediate
    _fPassP : REAL;                // 通过率中间量 [%] / Pass rate intermediate
    _fRetP  : REAL;                // 加权筛余率中间量 [%] / Weighted retention intermediate
END_VAR
VAR CONSTANT
    SSF_PCT_BASE : REAL := 100.0;  // 百分比基数 [%] / Percent base
    SSF_W_100    : REAL := 1.0;    // 100 目筛余权重 [-] / 100 mesh weight
    SSF_W_200    : REAL := 1.0;    // 200 目筛余权重 [-] / 200 mesh weight
    SSF_EPS      : REAL := 1.0E-6; // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fPass200Pct := 0.0;                                 // 通过率出口安全初值 [%] / Safe pass rate
fRetainPct := 0.0;                                  // 筛余率出口安全初值 [%] / Safe retention
fPassGram := 0.0;                                   // 通过质量出口安全初值 [g] / Safe passing mass
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fPassG := 0.0;                                     // 中间量清零 [g] / Clear passing mass
_fPassP := 0.0;                                     // 中间量清零 [%] / Clear pass rate
_fRetP := 0.0;                                      // 中间量清零 [%] / Clear retention

(* 段 2：非有限闸 —— 四个实数入参（R19 第一集） *)
IF (fMassTotal <> fMassTotal) OR ((fMassTotal - fMassTotal) <> (fMassTotal - fMassTotal)) THEN
    _bFault := TRUE;                                // 样品总质量非有限 / Non-finite total mass
END_IF
IF (fRetain100 <> fRetain100) OR ((fRetain100 - fRetain100) <> (fRetain100 - fRetain100)) THEN
    _bFault := TRUE;                                // 100 目筛余非有限 / Non-finite 100 mesh
END_IF
IF (fRetain200 <> fRetain200) OR ((fRetain200 - fRetain200) <> (fRetain200 - fRetain200)) THEN
    _bFault := TRUE;                                // 200 目筛余非有限 / Non-finite 200 mesh
END_IF
IF (fWaterPct <> fWaterPct) OR ((fWaterPct - fWaterPct) <> (fWaterPct - fWaterPct)) THEN
    _bFault := TRUE;                                // 含水率非有限 / Non-finite moisture
END_IF

(* 段 3：域闸 —— 总质量正域、筛余非负且不得超总质量、含水率区间 *)
IF (fMassTotal <= SSF_EPS) THEN
    _bFault := TRUE;                                // 总质量非正，比率除式失效 / Non-positive total mass
END_IF
IF (fRetain100 < 0.0) OR (fRetain200 < 0.0) THEN
    _bFault := TRUE;                                // 筛余质量负值 / Negative retained mass
END_IF
IF (fRetain100 + fRetain200) > fMassTotal THEN
    _bFault := TRUE;                                // 双筛余之和超总质量（称量矛盾） / Retained exceeds total
END_IF
IF (fWaterPct < 0.0) OR (fWaterPct > SSF_PCT_BASE) THEN
    _bFault := TRUE;                                // 含水率越域 / Moisture out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fPassG := fMassTotal - fRetain100 - fRetain200;                          // 200 目通过质量 [g] / Passing mass
    _fPassP := _fPassG / fMassTotal * SSF_PCT_BASE;                           // 通过率 [%] / Pass rate
    _fRetP := (fRetain100 * SSF_W_100 + fRetain200 * SSF_W_200) / fMassTotal * SSF_PCT_BASE;  // 加权筛余率 [%] / Weighted retention
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fPassG <> _fPassG) OR ((_fPassG - _fPassG) <> (_fPassG - _fPassG)) THEN
    _bFault := TRUE;                                // 通过质量非有限 / Non-finite passing mass
END_IF
IF (_fPassP <> _fPassP) OR ((_fPassP - _fPassP) <> (_fPassP - _fPassP)) THEN
    _bFault := TRUE;                                // 通过率非有限 / Non-finite pass rate
END_IF
IF (_fRetP <> _fRetP) OR ((_fRetP - _fRetP) <> (_fRetP - _fRetP)) THEN
    _bFault := TRUE;                                // 筛余率非有限 / Non-finite retention
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fPass200Pct := 0.0;                             // 安全侧：通过率改写字面量 / Safe literal
    fRetainPct := 0.0;                              // 安全侧：筛余率改写字面量 / Safe literal
    fPassGram := 0.0;                               // 安全侧：通过质量改写字面量 / Safe literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fPass200Pct := _fPassP;                         // 通过率出口 [%] / Pass rate outlet
    fRetainPct := _fRetP;                           // 加权筛余率出口 [%] / Retention outlet
    fPassGram := _fPassG;                           // 通过质量出口 [g] / Passing mass outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_StarchSlurryFinenessCalc := fPass200Pct;      // 返回值取 200 目通过率 / Return pass rate
END_FUNCTION
