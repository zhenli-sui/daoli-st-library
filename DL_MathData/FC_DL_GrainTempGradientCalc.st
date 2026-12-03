(*
  Component : FC_DL_GrainTempGradientCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 粮堆分层温度梯度计算：多层测点数组归一、层间梯度与结露风险指数输出。
              梯度 = (上层温度 − 下层温度) / 层间距；最大梯度取绝对值最大者；
              结露风险指数 = 最大梯度 / 参考梯度（> 1 判风险，信息级）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 温度 [℃]，层间距 [m]，梯度 [K/m]；6 层定长数组（1..6），层间距恒定。
  典型算例  : afLayerTempC = [18, 19, 22, 26, 28, 0]（nLayerCnt=5）、层间距 1.0 m
              → 相邻梯度 1/3/4/2 K/m → 最大梯度 4.0 K/m（第 3→4 层）
              → 参考梯度 2.0 K/m → 风险指数 2.0 > 1 → bCondRisk = TRUE
  边界安全  : 定长 ARRAY[1..6] 只用常量索引与正向递增循环（不使用动态边界函数）；
              nLayerCnt 夹 [2,6]；层间距正域闸（防除零）；参考梯度正域闸；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GrainTempGradientCalc : BOOL
VAR_INPUT
    afLayerTempC : ARRAY[1..6] OF LREAL;   // 分层温度（1 底层 … 6 顶层的输入顺序约定）[℃] / Layer temperatures
    nLayerCnt    : INT := 5;               // 有效层数 [层] / Valid layer count
    fLayerGapM   : LREAL := 1.0;           // 相邻层间距 [m] / Layer spacing
    fRefGradKpm  : LREAL := 2.0;           // 结露风险参考梯度 [K/m] / Reference gradient
    fEps         : LREAL := 1.0E-6;        // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fMaxGradKpm  : LREAL;                  // 最大层间梯度（带符号）[K/m] / Maximum gradient
    fAbsMaxGrad  : LREAL;                  // 最大梯度绝对值 [K/m] / Absolute maximum gradient
    fMeanTempC   : LREAL;                  // 有效层均温 [℃] / Mean temperature
    fRiskIndex   : LREAL;                  // 结露风险指数 [-] / Condensation risk index
    bCondRisk    : BOOL;                   // 结露风险判据 [-] / Condensation risk
    bValid       : BOOL;                   // 结果有效回执 [-] / Result validity receipt
    bBadInput    : BOOL;                   // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId       : UINT;                   // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;   // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;   // 入参域闸 [-] / Domain gate
    _nClamp  : INT;    // 夹界后的层数 [-] / Clamped layer count
    _fGrad   : LREAL;  // 当前梯度 [K/m] / Current gradient
    _fMaxG   : LREAL;  // 最大梯度（带符号）[K/m] / Maximum gradient
    _fAbsMax : LREAL;  // 最大梯度绝对值 [K/m] / Absolute maximum
    _fSum    : LREAL;  // 温度和 [℃] / Temperature sum
    _fMean   : LREAL;  // 均温 [℃] / Mean temperature
    _fRisk   : LREAL;  // 风险指数 [-] / Risk index
    _bRisk   : BOOL;   // 风险判据 [-] / Risk criterion
    _i       : INT;    // 层索引 [层] / Layer index
    _bOutFin : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR

(* 段 1 · 入参非有限闸（6 层逐项 + 标量） *)
_bFin := (fLayerGapM = fLayerGapM) AND (fRefGradKpm = fRefGradKpm) AND (fEps = fEps)
         AND (afLayerTempC[1] = afLayerTempC[1]) AND (afLayerTempC[2] = afLayerTempC[2])
         AND (afLayerTempC[3] = afLayerTempC[3]) AND (afLayerTempC[4] = afLayerTempC[4])
         AND (afLayerTempC[5] = afLayerTempC[5]) AND (afLayerTempC[6] = afLayerTempC[6]);
(* 段 2 · 层数夹界与域闸 *)
_nClamp := nLayerCnt;
IF _nClamp < 2 THEN
    _nClamp := 2;
ELSIF _nClamp > 6 THEN
    _nClamp := 6;
END_IF
_bDom := (nLayerCnt >= 2) AND (nLayerCnt <= 6) AND (fLayerGapM > fEps) AND (fRefGradKpm > fEps);

(* 段 3 · 主算式：均温 + 相邻层梯度（正向索引） *)
_fMaxG := 0.0;  _fAbsMax := 0.0;  _fSum := 0.0;  _fMean := 0.0;  _fRisk := 0.0;  _bRisk := FALSE;
IF _bFin AND _bDom THEN
    FOR _i := 1 TO _nClamp DO
        _fSum := _fSum + afLayerTempC[_i];
    END_FOR
    _fMean := _fSum / INT_TO_LREAL(_nClamp);                  // 均温，分母已夹 [2,6]
    FOR _i := 1 TO 5 DO
        IF _i < _nClamp THEN
            _fGrad := (afLayerTempC[_i + 1] - afLayerTempC[_i]) / fLayerGapM;   // 梯度 [K/m]
            IF ABS(_fGrad) > _fAbsMax THEN
                _fAbsMax := ABS(_fGrad);
                _fMaxG := _fGrad;
            END_IF
        END_IF
    END_FOR
    IF fRefGradKpm > fEps THEN
        _fRisk := _fAbsMax / fRefGradKpm;                     // 风险指数，分母已闸
    ELSE
        _fRisk := 0.0;
    END_IF
    _bRisk := _fRisk > 1.0;                                   // 判据取原始指数
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fMaxG <> _fMaxG) OR (_fAbsMax <> _fAbsMax) OR (_fMean <> _fMean) OR (_fRisk <> _fRisk)))
            AND (NOT (((_fMaxG - _fMaxG) <> (_fMaxG - _fMaxG))
                  OR ((_fAbsMax - _fAbsMax) <> (_fAbsMax - _fAbsMax))
                  OR ((_fMean - _fMean) <> (_fMean - _fMean))
                  OR ((_fRisk - _fRisk) <> (_fRisk - _fRisk))));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fMaxGradKpm := _fMaxG;
    fAbsMaxGrad := _fAbsMax;
    fMeanTempC  := _fMean;
    fRiskIndex  := _fRisk;
    bCondRisk   := _bRisk;
    bValid      := TRUE;
ELSE
    fMaxGradKpm := 0.0;
    fAbsMaxGrad := 0.0;
    fMeanTempC  := 0.0;
    fRiskIndex  := 0.0;
    bCondRisk   := FALSE;
    bValid      := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GrainTempGradientCalc := bValid;
END_FUNCTION
