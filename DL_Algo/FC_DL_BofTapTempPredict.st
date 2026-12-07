(*
  Component : FC_DL_BofTapTempPredict
  Category  : DL_Algo ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 出钢温度热平衡预测：铁水显热 + 吹炼反应热 - 废钢熔化吸热 - 渣料吸热 - 过程散热，
              除以钢水热容得终点温度。简化式（单位 kJ、kg、K）：
              T_tap = (W_hm·Cp_hm·T_hm + Q_reac - W_scrap·q_scrap - W_flux·Cp_slag·ΔT_slag - Q_loss)
                      / (W_steel·Cp_steel)
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 铁水 Cp 0.84 kJ/(kg·K)；钢水 Cp 0.84 kJ/(kg·K)；渣 Cp 1.20 kJ/(kg·K)；
              废钢熔化+过热综合热 1400 kJ/kg；反应热按吨铁 32000 kJ/t；散热取反应热的 8%。
  典型算例  : W_hm=200 t=200000 kg、T_hm=1350 ℃、W_scrap=20 t=20000 kg、W_flux=12223 kg、
              fYield=0.92、fTAmbC=25
              → Q_in  = 200000×0.84×1350 = 226.8E6 kJ；Q_reac = 200×32000 = 6.4E6 kJ
              → Q_scrap = 20000×1400 = 28.0E6 kJ
              → Q_flux = 12223×1.20×(1650-25) = 23.83E6 kJ；Q_loss = 8%×6.4E6 = 0.512E6 kJ
              → W_steel = (200000+20000)×0.92 = 202400 kg
              → T_tap = (226.8+6.4-28.0-23.83-0.512)E6 / (202400×0.84) ≈ 1041 ℃
              （算例用于验证单位链一致；工艺修正项由上层调参，本件只做热平衡骨架）
  边界安全  : 铁水量 / 收得率 / Cp 三处正域闸防除零；Scrap 与 flux 非负；三集合并集非有限双判；
              预测温度夹在 [0, 3000] ℃ 可表域并在越域时置信息级 bSaturated（不伪造实值）。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_BofTapTempPredict : BOOL
VAR_INPUT
    fHmWeightT   : LREAL := 200.0;    // 入炉铁水量 [t] / Hot metal weight
    fHmTempC     : LREAL := 1350.0;   // 入炉铁水温度 [℃] / Hot metal temperature
    fScrapWeightT: LREAL := 20.0;     // 废钢装入量 [t] / Scrap charge weight
    fFluxKg      : LREAL := 12223.0;  // 渣料总量 [kg] / Total flux mass
    fYieldRatio  : LREAL := 0.92;     // 钢水收得率 [-] / Steel yield ratio
    fTAmbC       : LREAL := 25.0;     // 环境基准温度 [℃] / Ambient reference temperature
    fEps         : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fQInKj       : LREAL;             // 输入显热 [kJ] / Input sensible heat
    fQOutKj      : LREAL;             // 吸收与损失合计 [kJ] / Total heat absorption and loss
    fSteelKg     : LREAL;             // 预测钢水量 [kg] / Predicted steel mass
    fTapTempC    : LREAL;             // 预测出钢温度 [℃] / Predicted tap temperature
    bSaturated   : BOOL;              // 温度越可表域被夹（信息级）[-] / Temperature clamped
    bValid       : BOOL;              // 结果有效回执 [-] / Result validity receipt
    bBadInput    : BOOL;             // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId       : UINT;              // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bNaN     : BOOL;    // 入参 NaN 集合判据 [-] / NaN detection
    _bInf     : BOOL;    // 入参 Inf 集合判据 [-] / Inf detection
    _bFin     : BOOL;    // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL;    // 入参域闸 [-] / Input domain gate
    _fQReac   : LREAL;   // 吹炼反应热 [kJ] / Reaction heat
    _fQLoss   : LREAL;   // 过程散热 [kJ] / Process heat loss
    _fQScrap  : LREAL;   // 废钢熔化吸热 [kJ] / Scrap melting heat
    _fQFlux   : LREAL;   // 渣料吸热 [kJ] / Flux sensible heat
    _fQIn     : LREAL;   // 输入显热中间量 [kJ] / Intermediate input heat
    _fQOut    : LREAL;   // 输出吸热中间量 [kJ] / Intermediate absorbed heat
    _fSteel   : LREAL;   // 钢水量中间量 [kg] / Intermediate steel mass
    _fTap     : LREAL;   // 温度中间量 [℃] / Intermediate temperature
    _bSat     : BOOL;    // 温度饱和标志 [-] / Saturation flag
    _bOutFin  : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_BTP_CP_HM    : LREAL := 0.84;      // 铁水比热 [kJ/(kg·K)] / Hot metal specific heat
    DL_BTP_CP_ST    : LREAL := 0.84;      // 钢水比热 [kJ/(kg·K)] / Steel specific heat
    DL_BTP_CP_SLAG  : LREAL := 1.20;      // 炉渣比热 [kJ/(kg·K)] / Slag specific heat
    DL_BTP_Q_SCRAP  : LREAL := 1400.0;    // 废钢熔化与过热综合热 [kJ/kg] / Scrap melt enthalpy
    DL_BTP_Q_REAC_T : LREAL := 32000.0;   // 吨铁反应热 [kJ/t] / Reaction heat per ton
    DL_BTP_LOSS_R   : LREAL := 0.08;      // 散热占反应热比例 [-] / Loss ratio
    DL_BTP_T_SLAG_K : LREAL := 1650.0;    // 炉渣目标温度 [℃] / Slag target temperature
    DL_BTP_KG2T     : LREAL := 1000.0;    // 千克到吨系数 [kg/t] / Kilograms to tons
    DL_BTP_TMIN     : LREAL := 0.0;       // 温度可表域下限 [℃] / Temperature lower bound
    DL_BTP_TMAX     : LREAL := 3000.0;    // 温度可表域上限 [℃] / Temperature upper bound
END_VAR

(* 段 1 · 入参非有限闸：显式枚举全部 7 个浮点入参 *)
_bNaN := (fHmWeightT <> fHmWeightT) OR (fHmTempC <> fHmTempC) OR (fScrapWeightT <> fScrapWeightT)
         OR (fFluxKg <> fFluxKg) OR (fYieldRatio <> fYieldRatio) OR (fTAmbC <> fTAmbC)
         OR (fEps <> fEps);
_bInf := ((fHmWeightT - fHmWeightT) <> (fHmWeightT - fHmWeightT))
         OR ((fHmTempC - fHmTempC) <> (fHmTempC - fHmTempC))
         OR ((fScrapWeightT - fScrapWeightT) <> (fScrapWeightT - fScrapWeightT))
         OR ((fFluxKg - fFluxKg) <> (fFluxKg - fFluxKg))
         OR ((fYieldRatio - fYieldRatio) <> (fYieldRatio - fYieldRatio))
         OR ((fTAmbC - fTAmbC) <> (fTAmbC - fTAmbC))
         OR ((fEps - fEps) <> (fEps - fEps));
_bFin := (NOT _bNaN) AND (NOT _bInf);
_bDom := (fHmWeightT > fEps) AND (fYieldRatio > fEps) AND (fYieldRatio <= 1.0)
         AND (fScrapWeightT >= 0.0) AND (fFluxKg >= 0.0)
         AND (fHmTempC >= DL_BTP_TMIN) AND (fHmTempC <= DL_BTP_TMAX);

(* 段 2 · 主算式：热平衡骨架（全 kJ / kg / K） *)
_fQReac := 0.0;  _fQLoss := 0.0;  _fQScrap := 0.0;  _fQFlux := 0.0;
_fQIn := 0.0;    _fQOut := 0.0;   _fSteel := 0.0;   _fTap := 0.0;
_bSat := FALSE;
IF _bFin AND _bDom THEN
    _fQReac  := fHmWeightT * DL_BTP_Q_REAC_T;                                  // 反应热 [kJ]
    _fQLoss  := _fQReac * DL_BTP_LOSS_R;                                       // 散热 [kJ]
    _fQScrap := fScrapWeightT * DL_BTP_KG2T * DL_BTP_Q_SCRAP;                  // 废钢吸热 [kJ]
    _fQFlux  := fFluxKg * DL_BTP_CP_SLAG * (DL_BTP_T_SLAG_K - fTAmbC);         // 渣料吸热 [kJ]
    _fQIn    := fHmWeightT * DL_BTP_KG2T * DL_BTP_CP_HM * fHmTempC + _fQReac;  // 输入合计 [kJ]
    _fQOut   := _fQScrap + _fQFlux + _fQLoss;                                  // 吸收合计 [kJ]
    _fSteel  := (fHmWeightT + fScrapWeightT) * DL_BTP_KG2T * fYieldRatio;      // 钢水量 [kg]
    IF _fSteel > fEps THEN
        _fTap := (_fQIn - _fQOut) / (_fSteel * DL_BTP_CP_ST);                  // 温度 [℃]，分母已闸
    ELSE
        _fTap := 0.0;                                                          // 钢水量退化 → 安全零
    END_IF
    (* 可表域夹取：判据取原始 _fTap（夹前），夹取后置信息级标志（R24 判据与出口同源） *)
    IF _fTap < DL_BTP_TMIN THEN
        _fTap := DL_BTP_TMIN;
        _bSat := TRUE;
    ELSIF _fTap > DL_BTP_TMAX THEN
        _fTap := DL_BTP_TMAX;
        _bSat := TRUE;
    END_IF
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fQIn <> _fQIn) OR (_fQOut <> _fQOut) OR (_fSteel <> _fSteel) OR (_fTap <> _fTap)))
            AND (NOT (((_fQIn - _fQIn) <> (_fQIn - _fQIn))
                  OR ((_fQOut - _fQOut) <> (_fQOut - _fQOut))
                  OR ((_fSteel - _fSteel) <> (_fSteel - _fSteel))
                  OR ((_fTap - _fTap) <> (_fTap - _fTap))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fQInKj    := _fQIn;
    fQOutKj   := _fQOut;
    fSteelKg  := _fSteel;
    fTapTempC := _fTap;
    bSaturated := _bSat;
    bValid    := TRUE;
ELSE
    fQInKj    := 0.0;                 // 故障安全侧：实值改写 0.0
    fQOutKj   := 0.0;
    fSteelKg  := 0.0;
    fTapTempC := 0.0;
    bSaturated := FALSE;
    bValid    := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_BofTapTempPredict := bValid;
END_FUNCTION
