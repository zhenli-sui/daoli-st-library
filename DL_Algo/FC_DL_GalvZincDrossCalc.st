(*
  Component : FC_DL_GalvZincDrossCalc
  Category  : DL_Algo ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 锌渣 / 锌灰生成速率模型：按锅温、铝含量、带入铁量与线速估算渣量 [kg/h]。
              dross = FeIn · kFe · (1 + (T - Tref)·kT) / (1 + Al%·kAl)
              ash   = kAsh · Speed（锌灰随线速与液面扰动上升，线性化）
  溯源      : clean-room 自研（本轮无开源溯源）。kFe / kT / kAl / kAsh 为标定系数，全部经文引脚给定。
  量纲系数  : 铁带入量 [kg/h]；锅温 [℃]；铝含量 [%]（1% = 0.01 比值）；线速 [m/min]。
  典型算例  : fFeInKgH=50、fPotTempC=460、fAlPct=0.20、fSpeedMpm=120、fTempRefC=450、fKFe=2.0、
              fKTPerK=0.01、fKAlPerPct=1.0、fKAsh=0.02
              → 温度因子 = 1 + 10×0.01 = 1.10；铝因子 = 1 + 0.20×1.0 = 1.20
              → dross = 50×2.0×1.10/1.20 = 91.67 kg/h；ash = 0.02×120 = 2.4 kg/h → 合计 94.07 kg/h
  边界安全  : 铝因子分母（1 + Al%·kAl）正域闸（防负铝含量使分母归零）；各系数非负域闸；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GalvZincDrossCalc : BOOL
VAR_INPUT
    fFeInKgH    : LREAL := 50.0;      // 带钢带入铁量 [kg/h] / Iron input carried by the strip
    fPotTempC   : LREAL := 460.0;     // 锌锅温度 [℃] / Zinc pot temperature
    fAlPct      : LREAL := 0.20;      // 锌液铝含量 [%] / Aluminium content in the bath
    fSpeedMpm   : LREAL := 120.0;     // 机组线速 [m/min] / Line speed
    fTempRefC   : LREAL := 450.0;     // 温度基准 [℃] / Temperature reference
    fKFe         : LREAL := 2.0;      // 铁致渣系数 [kg渣/kg铁] / Dross per kg iron
    fKTPerK     : LREAL := 0.01;      // 温度敏感系数 [1/K] / Temperature sensitivity
    fKAlPerPct  : LREAL := 1.0;       // 铝抑制系数 [1/%] / Aluminium suppression
    fKAsh       : LREAL := 0.02;      // 锌灰线速系数 [kg/(h·m/min)] / Ash per unit line speed
    fEps        : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fTempFactor : LREAL;              // 温度因子 [-] / Temperature factor
    fAlFactor   : LREAL;              // 铝抑制因子 [-] / Aluminium factor
    fDrossKgH   : LREAL;              // 锌渣生成速率 [kg/h] / Dross generation rate
    fAshKgH     : LREAL;              // 锌灰生成速率 [kg/h] / Ash generation rate
    fTotalKgH   : LREAL;              // 渣灰合计 [kg/h] / Total dross and ash
    bValid      : BOOL;               // 结果有效回执 [-] / Result validity receipt
    bBadInput   : BOOL;               // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId      : UINT;               // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fTFac   : LREAL;   // 温度因子中间量 [-] / Intermediate temperature factor
    _fAFac   : LREAL;   // 铝因子中间量 [-] / Intermediate aluminium factor
    _fDross  : LREAL;   // 渣量中间量 [kg/h] / Intermediate dross rate
    _fAsh    : LREAL;   // 灰量中间量 [kg/h] / Intermediate ash rate
    _fTotal  : LREAL;   // 合计中间量 [kg/h] / Intermediate total
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GZD_PCT2R : LREAL := 0.01;   // 百分比到比值 [-] / Percent to ratio
    DL_GZD_FACMIN: LREAL := 1.0;    // 温度因子下限（不允负渣量）[-] / Temperature factor floor
END_VAR

(* 段 1 · 入参非有限闸（全部 10 个浮点入参） *)
_bFin := (NOT ((fFeInKgH <> fFeInKgH) OR (fPotTempC <> fPotTempC) OR (fAlPct <> fAlPct)
          OR (fSpeedMpm <> fSpeedMpm) OR (fTempRefC <> fTempRefC) OR (fKFe <> fKFe)
          OR (fKTPerK <> fKTPerK) OR (fKAlPerPct <> fKAlPerPct) OR (fKAsh <> fKAsh) OR (fEps <> fEps)))
        AND (NOT (((fFeInKgH - fFeInKgH) <> (fFeInKgH - fFeInKgH))
              OR ((fPotTempC - fPotTempC) <> (fPotTempC - fPotTempC))
              OR ((fAlPct - fAlPct) <> (fAlPct - fAlPct))
              OR ((fSpeedMpm - fSpeedMpm) <> (fSpeedMpm - fSpeedMpm))
              OR ((fTempRefC - fTempRefC) <> (fTempRefC - fTempRefC))
              OR ((fKFe - fKFe) <> (fKFe - fKFe))
              OR ((fKTPerK - fKTPerK) <> (fKTPerK - fKTPerK))
              OR ((fKAlPerPct - fKAlPerPct) <> (fKAlPerPct - fKAlPerPct))
              OR ((fKAsh - fKAsh) <> (fKAsh - fKAsh))
              OR ((fEps - fEps) <> (fEps - fEps))));
_bDom := (fFeInKgH >= 0.0) AND (fSpeedMpm >= 0.0) AND (fAlPct >= 0.0) AND (fAlPct <= 10.0)
         AND (fKFe >= 0.0) AND (fKTPerK >= 0.0) AND (fKAlPerPct >= 0.0) AND (fKAsh >= 0.0)
         AND (fPotTempC >= 380.0) AND (fPotTempC <= 700.0);   // 锌锅工艺温度域

(* 段 2 · 主算式（铝因子分母合成为单体后统一判零） *)
_fTFac := 0.0;  _fAFac := 0.0;  _fDross := 0.0;  _fAsh := 0.0;  _fTotal := 0.0;
IF _bFin AND _bDom THEN
    _fTFac := 1.0 + (fPotTempC - fTempRefC) * fKTPerK;         // 温度因子
    IF _fTFac < DL_GZD_FACMIN THEN
        _fTFac := DL_GZD_FACMIN;                               // 防负渣量
    END_IF
    _fAFac := 1.0 + fAlPct * DL_GZD_PCT2R * fKAlPerPct;        // 铝因子（恒 ≥ 1，结构上不除零）
    IF _fAFac > fEps THEN
        _fDross := fFeInKgH * fKFe * _fTFac / _fAFac;          // 渣量 [kg/h]
    ELSE
        _fDross := 0.0;
    END_IF
    _fAsh   := fKAsh * fSpeedMpm;                              // 灰量 [kg/h]
    _fTotal := _fDross + _fAsh;
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fTFac <> _fTFac) OR (_fAFac <> _fAFac) OR (_fDross <> _fDross)
             OR (_fAsh <> _fAsh) OR (_fTotal <> _fTotal)))
            AND (NOT (((_fTFac - _fTFac) <> (_fTFac - _fTFac))
                  OR ((_fAFac - _fAFac) <> (_fAFac - _fAFac))
                  OR ((_fDross - _fDross) <> (_fDross - _fDross))
                  OR ((_fAsh - _fAsh) <> (_fAsh - _fAsh))
                  OR ((_fTotal - _fTotal) <> (_fTotal - _fTotal))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fTempFactor := _fTFac;
    fAlFactor   := _fAFac;
    fDrossKgH   := _fDross;
    fAshKgH     := _fAsh;
    fTotalKgH   := _fTotal;
    bValid      := TRUE;
ELSE
    fTempFactor := 0.0;
    fAlFactor   := 0.0;
    fDrossKgH   := 0.0;
    fAshKgH     := 0.0;
    fTotalKgH   := 0.0;
    bValid      := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GalvZincDrossCalc := bValid;
END_FUNCTION
