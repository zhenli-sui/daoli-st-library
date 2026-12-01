(*
  FC_DL_RovingHankCountCalc — 粗纱公制支数 Nm 与特数 tex 互算，并按实测重量偏差做支数补偿
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：方向 1，输入 tex = 28.0，实测 2.85 g/100m / 标准 2.80 g/100m
                → 偏差率 = (2.85-2.80)/2.80*100 = +1.7857 %
                → 补偿特数 = 28.0 * 2.85/2.80 = 28.5000 tex
                → 目标支数 = 1000 / 28.5 = 35.0877 Nm
  量纲说明：tex = g/1000m，Nm = 1000m/g，故 Nm = 1000 / tex；1000 为量纲基数，无漂移系数
*)
FUNCTION FC_DL_RovingHankCountCalc : REAL
VAR_INPUT
    iDir       : INT := 1;      // 换算方向 1=特数转公制支数 2=公制支数转特数 [-] / Conversion direction
    fCountIn   : REAL := 28.0;  // 输入支数值，方向决定量纲 [tex 或 Nm] / Input count value
    fWeightAct : REAL := 2.85;  // 粗纱实测重量 [g/100m] / Measured roving weight
    fWeightStd : REAL := 2.80;  // 粗纱标准重量 [g/100m] / Standard roving weight
END_VAR
VAR_OUTPUT
    fCountOut : REAL;           // 补偿后目标制式支数值 [tex 或 Nm] / Compensated target count
    fMeanTex  : REAL;           // 补偿后统一基准特数 [tex] / Compensated tex basis
    fDevPct   : REAL;           // 重量偏差率 [%] / Weight deviation percentage
    bValid    : BOOL;           // 结果有效 [-] / Result valid
    bFault    : BOOL;           // 故障标志（入参/中间量/出口任一非有限或越域）[-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;             // 故障累积位，末尾单点裁决 [-] / Fault accumulator
    _fTex   : REAL;             // 归一特数中间量 [tex] / Normalised tex intermediate
    _fTexC  : REAL;             // 重量偏差补偿后特数 [tex] / Compensated tex
    _fPct   : REAL;             // 偏差率中间量 [%] / Deviation percentage intermediate
    _fWork  : REAL;             // 出口候选值 [tex 或 Nm] / Outlet candidate
END_VAR
VAR CONSTANT
    RHC_TEX_BASE : REAL := 1000.0;  // 特数与公制支数换算基数 [m/kg] / Tex to Nm base
    RHC_EPS      : REAL := 1.0E-6;  // 实数正域容差 [-] / Real positive-domain epsilon
END_VAR

(* 段 1：出口与保持量安全侧预置（R21） *)
fCountOut := 0.0;                                   // 支数出口安全初值 [tex 或 Nm] / Safe count
fMeanTex := 0.0;                                    // 特数出口安全初值 [tex] / Safe tex
fDevPct := 0.0;                                     // 偏差率出口安全初值 [%] / Safe deviation
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fTex := 0.0;                                       // 中间量清零 [tex] / Clear tex
_fTexC := 0.0;                                      // 中间量清零 [tex] / Clear compensated tex
_fPct := 0.0;                                       // 中间量清零 [%] / Clear deviation
_fWork := 0.0;                                      // 出口候选清零 [-] / Clear candidate

(* 段 2：非有限闸 —— 入参集合（R19 三集合并集之第一集） *)
IF (fCountIn <> fCountIn) OR ((fCountIn - fCountIn) <> (fCountIn - fCountIn)) THEN
    _bFault := TRUE;                                // 输入支数 NaN 或 Inf / Non-finite input count
END_IF
IF (fWeightAct <> fWeightAct) OR ((fWeightAct - fWeightAct) <> (fWeightAct - fWeightAct)) THEN
    _bFault := TRUE;                                // 实测重量 NaN 或 Inf / Non-finite actual weight
END_IF
IF (fWeightStd <> fWeightStd) OR ((fWeightStd - fWeightStd) <> (fWeightStd - fWeightStd)) THEN
    _bFault := TRUE;                                // 标准重量 NaN 或 Inf / Non-finite standard weight
END_IF

(* 段 3：域闸 —— 方向码域与除式分母正域（判据同源于原始值 R24） *)
IF (iDir < 1) OR (iDir > 2) THEN
    _bFault := TRUE;                                // 方向码越域 / Direction code out of range
END_IF
IF (fCountIn <= RHC_EPS) OR (fWeightAct <= RHC_EPS) OR (fWeightStd <= RHC_EPS) THEN
    _bFault := TRUE;                                // 支数或重量非正，除式分母与比例基准失效 / Non-positive divisor
END_IF

(* 段 4：意图计算（仅无故障时执行；本段不写任何对外出口） *)
IF NOT _bFault THEN
    IF iDir = 1 THEN
        _fTex := fCountIn;                                         // 方向 1：输入即特数 [tex] / Input is tex
    ELSE
        _fTex := RHC_TEX_BASE / fCountIn;                          // 方向 2：公制支数转特数 [tex] / Nm to tex
    END_IF
    _fPct := (fWeightAct - fWeightStd) / fWeightStd * 100.0;       // 重量偏差率 [%] / Weight deviation rate
    _fTexC := _fTex * (fWeightAct / fWeightStd);                   // 偏重按比例放大特数 [tex] / Compensated tex
    IF iDir = 1 THEN
        _fWork := _fTexC;                                          // 目标为特数 [tex] / Target tex
    ELSE
        _fWork := RHC_TEX_BASE / _fTexC;                           // 补偿特数转公制支数 [Nm] / Tex to Nm
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 三集合并集之第二集） *)
IF (_fTex <> _fTex) OR ((_fTex - _fTex) <> (_fTex - _fTex)) THEN
    _bFault := TRUE;                                // 归一特数非有限 / Non-finite normalised tex
END_IF
IF (_fTexC <> _fTexC) OR ((_fTexC - _fTexC) <> (_fTexC - _fTexC)) THEN
    _bFault := TRUE;                                // 补偿特数非有限 / Non-finite compensated tex
END_IF
IF (_fPct <> _fPct) OR ((_fPct - _fPct) <> (_fPct - _fPct)) THEN
    _bFault := TRUE;                                // 偏差率非有限 / Non-finite deviation
END_IF
IF (_fWork <> _fWork) OR ((_fWork - _fWork) <> (_fWork - _fWork)) THEN
    _bFault := TRUE;                                // 出口候选非有限 / Non-finite candidate
END_IF

(* 段 5：统一出口闸（本函数唯一裁决点；故障时全部实值出口改写字面量安全值 R19/R22） *)
IF _bFault THEN
    fCountOut := 0.0;                               // 安全侧：支数出口改写字面量 / Safe literal
    fMeanTex := 0.0;                                // 安全侧：特数出口改写字面量 / Safe literal
    fDevPct := 0.0;                                 // 安全侧：偏差率出口改写字面量 / Safe literal
    bValid := FALSE;                                // 有效性置假 [-] / Invalid
ELSE
    fCountOut := _fWork;                            // 目标制式支数出口 [tex 或 Nm] / Target count
    fMeanTex := _fTexC;                             // 补偿特数出口 [tex] / Compensated tex
    fDevPct := _fPct;                               // 偏差率出口 [%] / Deviation outlet
    bValid := TRUE;                                 // 有效性置真 [-] / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像输出 [-] / Fault mirror
FC_DL_RovingHankCountCalc := fCountOut;             // 返回值取目标制式支数 / Return target count
END_FUNCTION
