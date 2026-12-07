(*
  Component : FC_DL_BofOxygenFlowCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 按炉容（入炉铁水量）、入炉铁水碳与目标终点碳折算吹氧累积量与吹氧流量 [Nm3, Nm3/h]。
              简化氧平衡：脱碳量 = 铁水量 × 碳差；氧量 = 脱碳量 × 氧单耗系数；流量 = 氧量 / 吹炼时长。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 1 t = 1000 kg；C→CO 需 0.933 Nm3 O2/kg C，C→CO2 需 1.866 Nm3 O2/kg C，
              混合反应取 1.10 Nm3 O2/kg C（工艺经验值为本件唯一经验系数，可经引脚改写）。
  典型算例  : fHmWeightT=200、fCInitPct=4.20、fCTargetPct=0.05、fBlowMin=15、fO2MixCoef=1.10
              → fDecarbKg = 200×1000×(4.20-0.05)/100 = 8300 kg
              → fO2VolNm3 = 8300×1.10 = 9130 Nm3
              → fO2FlowNm3h = 9130×60/15 = 36520 Nm3/h
              → fO2PerTon = 9130/200 = 45.65 Nm3/t
  边界安全  : 铁水量正域闸、碳差正域闸、吹炼时长正域闸（防除零）；入参 ∪ 中间量 ∪ 出口三集合并集
              非有限双判（NaN 自反 + Inf 差值自减）；域外一律把实值出口改写到 0.0（禁 NaN/Inf 直穿）。
  复用      : 无（不引用其他库件，R16 内联实现）。
*)
FUNCTION FC_DL_BofOxygenFlowCalc : BOOL
VAR_INPUT
    fHmWeightT  : LREAL := 200.0;   // 入炉铁水量（炉容口径）[t] / Hot metal weight charged
    fCInitPct   : LREAL := 4.20;    // 入炉铁水碳含量 [%] / Initial carbon content
    fCTargetPct : LREAL := 0.05;    // 目标终点碳含量 [%] / Target end-point carbon
    fBlowMin    : LREAL := 15.0;    // 计划吹炼时长 [min] / Planned blowing duration
    fO2MixCoef  : LREAL := 1.10;    // 脱碳氧单耗系数 [Nm3 O2/kg C] / Oxygen per kg carbon
    fEps        : LREAL := 1.0E-6;  // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fDecarbKg   : LREAL;            // 脱碳量 [kg] / Decarburised carbon mass
    fO2VolNm3   : LREAL;            // 累积氧量 [Nm3] / Cumulative oxygen volume
    fO2FlowNm3h : LREAL;            // 吹氧流量 [Nm3/h] / Oxygen flow rate
    fO2PerTon   : LREAL;            // 吨铁氧耗 [Nm3/t] / Oxygen per ton of hot metal
    bValid      : BOOL;             // 结果有效回执 [-] / Result validity receipt
    bBadInput   : BOOL;             // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId      : UINT;             // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限 [码] / Event code
END_VAR
VAR
    _bNaN     : BOOL;   // 入参 NaN 集合判据 [-] / NaN detection over inputs
    _bInf     : BOOL;   // 入参 Inf 集合判据 [-] / Inf detection over inputs
    _bFin     : BOOL;   // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL;   // 入参域闸（含防除零）[-] / Input domain gate
    _fDecarb  : LREAL;  // 脱碳量中间量 [kg] / Intermediate decarb mass
    _fO2      : LREAL;  // 氧量中间量 [Nm3] / Intermediate oxygen volume
    _fFlow    : LREAL;  // 流量中间量 [Nm3/h] / Intermediate flow
    _fPerTon  : LREAL;  // 吨耗中间量 [Nm3/t] / Intermediate per-ton consumption
    _bOutFin  : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR

(* 段 1 · 入参非有限闸：显式枚举全部 6 个浮点入参（R19 全集覆盖） *)
_bNaN := (fHmWeightT <> fHmWeightT) OR (fCInitPct <> fCInitPct) OR (fCTargetPct <> fCTargetPct)
         OR (fBlowMin <> fBlowMin) OR (fO2MixCoef <> fO2MixCoef) OR (fEps <> fEps);
_bInf := ((fHmWeightT - fHmWeightT) <> (fHmWeightT - fHmWeightT))
         OR ((fCInitPct - fCInitPct) <> (fCInitPct - fCInitPct))
         OR ((fCTargetPct - fCTargetPct) <> (fCTargetPct - fCTargetPct))
         OR ((fBlowMin - fBlowMin) <> (fBlowMin - fBlowMin))
         OR ((fO2MixCoef - fO2MixCoef) <> (fO2MixCoef - fO2MixCoef))
         OR ((fEps - fEps) <> (fEps - fEps));
_bFin := (NOT _bNaN) AND (NOT _bInf);
_bDom := (fHmWeightT > fEps)              // 铁水量正域（分母） / Positive hot metal weight
         AND ((fCInitPct - fCTargetPct) > fEps)   // 碳差正域（逆吹无意义） / Positive carbon drop
         AND (fBlowMin > fEps)            // 吹炼时长正域（防除零） / Positive blow time
         AND (fO2MixCoef > fEps);         // 氧耗系数正域 / Positive oxygen coefficient

(* 段 2 · 主算式：仅在双闸通过时求值，域外用安全零占位 *)
IF _bFin AND _bDom THEN
    _fDecarb := fHmWeightT * 1000.0 * (fCInitPct - fCTargetPct) * 0.01;   // 脱碳量 [kg]
    _fO2     := _fDecarb * fO2MixCoef;                                    // 氧量 [Nm3]
    _fFlow   := _fO2 * 60.0 / fBlowMin;                                   // 流量 [Nm3/h]，分母已闸
    _fPerTon := _fO2 / fHmWeightT;                                        // 吨耗 [Nm3/t]，分母已闸
ELSE
    _fDecarb := 0.0;                                                      // 域外中间量归零
    _fO2     := 0.0;
    _fFlow   := 0.0;
    _fPerTon := 0.0;
END_IF

(* 段 3 · 出口集非有限闸：中间量经运算后复检（防溢出产 Inf） *)
_bOutFin := (NOT ((_fDecarb <> _fDecarb) OR (_fO2 <> _fO2) OR (_fFlow <> _fFlow) OR (_fPerTon <> _fPerTon)))
            AND (NOT (((_fDecarb - _fDecarb) <> (_fDecarb - _fDecarb))
                  OR ((_fO2 - _fO2) <> (_fO2 - _fO2))
                  OR ((_fFlow - _fFlow) <> (_fFlow - _fFlow))
                  OR ((_fPerTon - _fPerTon) <> (_fPerTon - _fPerTon))));

(* 段 4 · 唯一最终裁决段：判据与出口同源，故障时实值出口改写到安全值 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;                        // 入参域外
ELSIF NOT _bOutFin THEN
    uErrId := 2;                        // 结果非有限
ELSE
    uErrId := 0;                        // 无事件
END_IF
IF (uErrId = 0) THEN
    fDecarbKg   := _fDecarb;            // 实值出口
    fO2VolNm3   := _fO2;
    fO2FlowNm3h := _fFlow;
    fO2PerTon   := _fPerTon;
    bValid      := TRUE;
ELSE
    fDecarbKg   := 0.0;                 // 故障安全侧：实值改写为 0.0
    fO2VolNm3   := 0.0;
    fO2FlowNm3h := 0.0;
    fO2PerTon   := 0.0;
    bValid      := FALSE;
END_IF
bBadInput := (uErrId <> 0);             // 标志与码位同源（R45 配对）
FC_DL_BofOxygenFlowCalc := bValid;      // 函数返回值 = 有效回执（单点赋值）
END_FUNCTION
