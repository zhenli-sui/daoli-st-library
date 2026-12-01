(*
  FC_DL_CardingSliverWeightCalc — 梳棉生条定量 g/5m 与牵伸倍数双向换算
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：方向 1，棉卷定量 420 g/m，生条 23.33 g/5m
                → 生条每米 = 23.33 / 5 = 4.666 g/m
                → 牵伸倍数 = 420 / 4.666 = 90.01 倍
                方向 2 回代：420 / 90 = 4.6667 g/m → * 5 = 23.333 g/5m，闭合
  量纲说明：定量以 g/5m 记（梳棉行业口径），每米值 = 5m 值 / 5；牵伸倍数无量纲
*)
FUNCTION FC_DL_CardingSliverWeightCalc : REAL
VAR_INPUT
    iMode      : INT := 1;          // 换算方向 1=已知定量反算牵伸 2=已知牵伸正算定量 [-] / Conversion mode
    fLapWeight : REAL := 420.0;     // 棉卷定量 [g/m] / Lap linear density
    fSliverW5m : REAL := 23.33;     // 生条定量 [g/5m] / Carded sliver weight per 5 m
    fDraft     : REAL := 90.0;      // 牵伸倍数，方向 2 使用 [-] / Draft ratio for mode 2
END_VAR
VAR_OUTPUT
    fSliverOut : REAL;              // 生条定量出口 [g/5m] / Sliver weight outlet
    fDraftOut  : REAL;              // 牵伸倍数出口 [-] / Draft ratio outlet
    fSliverGpm : REAL;              // 生条每米定量 [g/m] / Sliver weight per metre
    bValid     : BOOL;              // 结果有效 [-] / Result valid
    bFault     : BOOL;              // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                 // 故障累积位 [-] / Fault accumulator
    _fSlGpm : REAL;                 // 生条每米定量中间量 [g/m] / Sliver per metre intermediate
    _fDraft : REAL;                 // 牵伸倍数中间量 [-] / Draft intermediate
    _fSl5m  : REAL;                 // 生条 5 米定量中间量 [g/5m] / Sliver per 5 m intermediate
END_VAR
VAR CONSTANT
    CSW_M5      : REAL := 5.0;      // 5 米折算基数 [m] / Five-metre basis
    CSW_EPS     : REAL := 1.0E-6;   // 实数正域容差 [-] / Positive-domain epsilon
    CSW_DRAFT_MAX : REAL := 300.0;  // 梳棉牵伸可置信上限（超限判组态错）[-] / Draft plausibility ceiling
END_VAR

(* 段 1：出口与保持量安全侧预置（R21） *)
fSliverOut := 0.0;                                  // 定量出口安全初值 [g/5m] / Safe sliver weight
fDraftOut := 0.0;                                   // 牵伸出口安全初值 [-] / Safe draft
fSliverGpm := 0.0;                                  // 每米定量出口安全初值 [g/m] / Safe per-metre weight
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fSlGpm := 0.0;                                     // 中间量清零 [g/m] / Clear per-metre weight
_fDraft := 0.0;                                     // 中间量清零 [-] / Clear draft
_fSl5m := 0.0;                                      // 中间量清零 [g/5m] / Clear five-metre weight

(* 段 2：非有限闸 —— 全部实数入参（R19 入参集合） *)
IF (fLapWeight <> fLapWeight) OR ((fLapWeight - fLapWeight) <> (fLapWeight - fLapWeight)) THEN
    _bFault := TRUE;                                // 棉卷定量非有限 / Non-finite lap weight
END_IF
IF (fSliverW5m <> fSliverW5m) OR ((fSliverW5m - fSliverW5m) <> (fSliverW5m - fSliverW5m)) THEN
    _bFault := TRUE;                                // 生条定量非有限 / Non-finite sliver weight
END_IF
IF (fDraft <> fDraft) OR ((fDraft - fDraft) <> (fDraft - fDraft)) THEN
    _bFault := TRUE;                                // 牵伸倍数非有限 / Non-finite draft
END_IF

(* 段 3：域闸 —— 方向码、正域与牵伸可信区间 *)
IF (iMode < 1) OR (iMode > 2) THEN
    _bFault := TRUE;                                // 方向码越域 / Mode code out of range
END_IF
IF (fLapWeight <= CSW_EPS) THEN
    _bFault := TRUE;                                // 棉卷定量非正，方向 1 除式失效 / Non-positive lap weight
END_IF
IF (fDraft < -CSW_EPS) OR (fDraft > CSW_DRAFT_MAX) THEN
    _bFault := TRUE;                                // 牵伸越域（含负值） / Draft out of range
END_IF
IF (iMode = 1) AND (fSliverW5m <= CSW_EPS) THEN
    _bFault := TRUE;                                // 方向 1 需生条定量为正作分母 / Mode 1 needs positive sliver
END_IF
IF (iMode = 2) AND (fDraft <= CSW_EPS) THEN
    _bFault := TRUE;                                // 方向 2 需牵伸为正作分母 / Mode 2 needs positive draft
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    IF iMode = 1 THEN
        _fSlGpm := fSliverW5m / CSW_M5;                         // 生条每米定量 [g/m] / Per metre
        _fDraft := fLapWeight / _fSlGpm;                        // 牵伸倍数 = 喂入定量 / 输出定量 [-] / Draft
        _fSl5m := fSliverW5m;                                   // 定量直通 [g/5m] / Straight through
    ELSE
        _fSlGpm := fLapWeight / fDraft;                         // 输出每米定量 [g/m] / Output per metre
        _fSl5m := _fSlGpm * CSW_M5;                             // 折算 5 米定量 [g/5m] / Per 5 m
        _fDraft := fDraft;                                      // 牵伸直通 [-] / Straight through
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 中间量集合） *)
IF (_fSlGpm <> _fSlGpm) OR ((_fSlGpm - _fSlGpm) <> (_fSlGpm - _fSlGpm)) THEN
    _bFault := TRUE;                                // 每米定量非有限 / Non-finite per-metre weight
END_IF
IF (_fDraft <> _fDraft) OR ((_fDraft - _fDraft) <> (_fDraft - _fDraft)) THEN
    _bFault := TRUE;                                // 牵伸非有限 / Non-finite draft
END_IF
IF (_fSl5m <> _fSl5m) OR ((_fSl5m - _fSl5m) <> (_fSl5m - _fSl5m)) THEN
    _bFault := TRUE;                                // 5 米定量非有限 / Non-finite five-metre weight
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fSliverOut := 0.0;                              // 安全侧：定量出口改写字面量 / Safe literal
    fDraftOut := 0.0;                               // 安全侧：牵伸出口改写字面量 / Safe literal
    fSliverGpm := 0.0;                              // 安全侧：每米定量改写字面量 / Safe literal
    bValid := FALSE;                                // 有效性置假 [-] / Invalid
ELSE
    fSliverOut := _fSl5m;                           // 生条定量出口 [g/5m] / Sliver outlet
    fDraftOut := _fDraft;                           // 牵伸倍数出口 [-] / Draft outlet
    fSliverGpm := _fSlGpm;                          // 每米定量出口 [g/m] / Per-metre outlet
    bValid := TRUE;                                 // 有效性置真 [-] / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像输出 [-] / Fault mirror
FC_DL_CardingSliverWeightCalc := fSliverOut;        // 返回值取生条定量 / Return sliver weight
END_FUNCTION
