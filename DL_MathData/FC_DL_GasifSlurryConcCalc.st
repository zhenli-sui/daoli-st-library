(*
  Component : FC_DL_GasifSlurryConcCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 煤浆浓度与密度、流量互算，含固含量与添加剂折算（1~3 组分参数化）。
              干基质量流量 = 浆流量 × 密度 × 浓度；浓度由干基/湿基比值定义；
              添加剂按干煤比例折算。多组分（煤 + 添加剂 1 + 添加剂 2）按干基加权求和。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 浓度 % → 比值 ×0.01；流量 m3/h；密度 kg/m3；结果 kg/h；
              1 t/h = 1000 kg/h，1 kg/m3 = 1 g/L。
  典型算例  : fSlurryM3h=60、fDensKgM3=1180、fConcPct=62、fAdd1Pct=0.30、fAdd2Pct=0.10
              → 浆质量流量 = 60×1180 = 70800 kg/h
              → 干煤 = 70800×0.62 = 43896 kg/h；水 = 70800−43896 = 26904 kg/h
              → 添加剂 1 = 43896×0.003 = 131.7 kg/h；添加剂 2 = 43.9 kg/h
  边界安全  : 浓度隶属 (0,100)、密度正域、流量非负域闸（防除零与负料）；添加剂比例 [0,10]；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GasifSlurryConcCalc : BOOL
VAR_INPUT
    fSlurryM3h  : LREAL := 60.0;     // 煤浆体积流量 [m3/h] / Slurry volumetric flow
    fDensKgM3   : LREAL := 1180.0;   // 煤浆密度 [kg/m3] / Slurry density
    fConcPct    : LREAL := 62.0;     // 干基浓度 [%] / Dry-basis concentration
    fAdd1Pct    : LREAL := 0.30;     // 添加剂 1 占干煤比例 [%] / Additive 1 ratio on dry coal
    fAdd2Pct    : LREAL := 0.10;     // 添加剂 2 占干煤比例 [%] / Additive 2 ratio on dry coal
    fEps        : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fMassKgH    : LREAL;             // 浆质量流量 [kg/h] / Slurry mass flow
    fDryCoalKgH : LREAL;             // 干煤流量 [kg/h] / Dry coal flow
    fWaterKgH   : LREAL;             // 水流量 [kg/h] / Water flow
    fAdd1KgH    : LREAL;             // 添加剂 1 流量 [kg/h] / Additive 1 flow
    fAdd2KgH    : LREAL;             // 添加剂 2 流量 [kg/h] / Additive 2 flow
    bValid      : BOOL;              // 结果有效回执 [-] / Result validity receipt
    bBadInput   : BOOL;              // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId      : UINT;              // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fMass   : LREAL;   // 浆质量中间量 [kg/h] / Intermediate slurry mass flow
    _fDry    : LREAL;   // 干煤中间量 [kg/h] / Intermediate dry coal
    _fWater  : LREAL;   // 水中间量 [kg/h] / Intermediate water
    _fAdd1   : LREAL;   // 添加剂 1 中间量 [kg/h] / Intermediate additive 1
    _fAdd2   : LREAL;   // 添加剂 2 中间量 [kg/h] / Intermediate additive 2
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GSC_PCT2R : LREAL := 0.01;   // 百分比到比值 [-] / Percent to ratio
END_VAR

(* 段 1 · 入参非有限闸（全部 6 个浮点入参） *)
_bFin := (fSlurryM3h = fSlurryM3h) AND (fDensKgM3 = fDensKgM3) AND (fConcPct = fConcPct)
         AND (fAdd1Pct = fAdd1Pct) AND (fAdd2Pct = fAdd2Pct) AND (fEps = fEps);
(* 段 2 · 域闸：浓度 (0,100)、密度与流量正域、添加剂比例 [0,10] % *)
_bDom := (fSlurryM3h >= 0.0) AND (fDensKgM3 > fEps) AND (fConcPct > fEps) AND (fConcPct < 100.0)
         AND (fAdd1Pct >= 0.0) AND (fAdd1Pct <= 10.0)
         AND (fAdd2Pct >= 0.0) AND (fAdd2Pct <= 10.0);

(* 段 3 · 主算式 *)
_fMass := 0.0;  _fDry := 0.0;  _fWater := 0.0;  _fAdd1 := 0.0;  _fAdd2 := 0.0;
IF _bFin AND _bDom THEN
    _fMass  := fSlurryM3h * fDensKgM3;                        // 浆质量流量 [kg/h]
    _fDry   := _fMass * fConcPct * DL_GSC_PCT2R;              // 干煤 [kg/h]
    _fWater := _fMass - _fDry;                                // 水 [kg/h]
    _fAdd1  := _fDry * fAdd1Pct * DL_GSC_PCT2R;               // 添加剂 1 [kg/h]
    _fAdd2  := _fDry * fAdd2Pct * DL_GSC_PCT2R;               // 添加剂 2 [kg/h]
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fMass <> _fMass) OR (_fDry <> _fDry) OR (_fWater <> _fWater)
             OR (_fAdd1 <> _fAdd1) OR (_fAdd2 <> _fAdd2)))
            AND (NOT (((_fMass - _fMass) <> (_fMass - _fMass))
                  OR ((_fDry - _fDry) <> (_fDry - _fDry))
                  OR ((_fWater - _fWater) <> (_fWater - _fWater))
                  OR ((_fAdd1 - _fAdd1) <> (_fAdd1 - _fAdd1))
                  OR ((_fAdd2 - _fAdd2) <> (_fAdd2 - _fAdd2))));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fMassKgH    := _fMass;
    fDryCoalKgH := _fDry;
    fWaterKgH   := _fWater;
    fAdd1KgH    := _fAdd1;
    fAdd2KgH    := _fAdd2;
    bValid      := TRUE;
ELSE
    fMassKgH    := 0.0;
    fDryCoalKgH := 0.0;
    fWaterKgH   := 0.0;
    fAdd1KgH    := 0.0;
    fAdd2KgH    := 0.0;
    bValid      := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GasifSlurryConcCalc := bValid;
END_FUNCTION
