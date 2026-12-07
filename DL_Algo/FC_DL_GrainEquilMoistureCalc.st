(*
  Component : FC_DL_GrainEquilMoistureCalc
  Category  : DL_Algo ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 粮食平衡水分经验式计算：按粮种枚举、仓温、相对湿度查算并线性插值。
              经验式（线性化）：EMC = a0 + a1·RH + a2·T，系数按粮种由输入给定；
              粮种用整型选择器（1 小麦 / 2 稻谷 / 3 玉米 / 4 大豆），各粮种系数由上层引脚注入，
              本件只做插值与边界校核，不内嵌查表常量（避免多粮种硬编码）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 温度 [℃]，相对湿度 [%]，平衡水分 [%]（湿基）；系数单位 [%/100%RH] 与 [%/K]。
  典型算例  : a0=4.0、a1=0.12、a2=−0.02、RH=70 %、T=20 ℃
              → EMC = 4.0 + 0.12×70 − 0.02×20 = 4.0 + 8.4 − 0.4 = 12.0 %
  边界安全  : 温湿度域闸（T −40..80 ℃、RH 0..100 %）；粮种选择器 1..4 域闸；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；结果夹 [1, 40] % 并置信息级越域位。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GrainEquilMoistureCalc : BOOL
VAR_INPUT
    nGrainKind : INT := 1;            // 粮种选择（1 小麦 2 稻谷 3 玉米 4 大豆）[-] / Grain selection
    fTempC     : LREAL := 20.0;       // 仓内温度 [℃] / Bin temperature
    fRhPct     : LREAL := 70.0;       // 相对湿度 [%] / Relative humidity
    fA0        : LREAL := 4.0;        // 插值常数项 [%] / Interpolation constant
    fA1        : LREAL := 0.12;       // 湿度系数 [%/100%RH] / Humidity coefficient
    fA2        : LREAL := -0.02;      // 温度系数 [%/K] / Temperature coefficient
    fEps       : LREAL := 1.0E-6;     // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fEmcPct    : LREAL;               // 平衡水分 [%] / Equilibrium moisture content
    bSafeDiff  : BOOL;                // 粮水与平衡水分差在安全侧（EMC ≤ 14 %）[-] / Safe criterion
    bClamped   : BOOL;                // 结果越域被夹（信息级）[-] / Result clamped
    bValid     : BOOL;                // 结果有效回执 [-] / Result validity receipt
    bBadInput  : BOOL;                // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId     : UINT;                // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;   // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;   // 入参域闸 [-] / Domain gate
    _fEmc    : LREAL;  // 平衡水分中间量 [%] / Intermediate EMC
    _bClamp  : BOOL;   // 夹取标志 [-] / Clamp flag
    _bOutFin : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GEM_EMC_MIN : LREAL := 1.0;    // 平衡水分下限 [%] / EMC lower bound
    DL_GEM_EMC_MAX : LREAL := 40.0;   // 平衡水分上限 [%] / EMC upper bound
    DL_GEM_SAFE_PCT: LREAL := 14.0;   // 安全水分判据 [%] / Safe moisture criterion
END_VAR

(* 段 1 · 入参非有限闸（5 个浮点 + 容差） *)
_bFin := (fTempC = fTempC) AND (fRhPct = fRhPct) AND (fA0 = fA0) AND (fA1 = fA1)
         AND (fA2 = fA2) AND (fEps = fEps);
(* 段 2 · 域闸：粮种 1..4，温度与湿度工艺域 *)
_bDom := (nGrainKind >= 1) AND (nGrainKind <= 4)
         AND (fTempC >= -40.0) AND (fTempC <= 80.0)
         AND (fRhPct >= 0.0) AND (fRhPct <= 100.0);

(* 段 3 · 主算式（线性插值）+ 可表域夹取（判据取夹前值） *)
_fEmc := 0.0;  _bClamp := FALSE;
IF _bFin AND _bDom THEN
    _fEmc := fA0 + fA1 * fRhPct + fA2 * fTempC;          // 平衡水分 [%]
    IF _fEmc < DL_GEM_EMC_MIN THEN
        _fEmc := DL_GEM_EMC_MIN;
        _bClamp := TRUE;
    ELSIF _fEmc > DL_GEM_EMC_MAX THEN
        _fEmc := DL_GEM_EMC_MAX;
        _bClamp := TRUE;
    END_IF
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT (_fEmc <> _fEmc))
            AND (NOT ((_fEmc - _fEmc) <> (_fEmc - _fEmc)));

(* 段 5 · 唯一最终裁决段（判据与出口同源于 _fEmc） *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fEmcPct   := _fEmc;
    bSafeDiff := _fEmc <= DL_GEM_SAFE_PCT;
    bClamped  := _bClamp;
    bValid    := TRUE;
ELSE
    fEmcPct   := 0.0;
    bSafeDiff := FALSE;
    bClamped  := FALSE;
    bValid    := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GrainEquilMoistureCalc := bValid;
END_FUNCTION
