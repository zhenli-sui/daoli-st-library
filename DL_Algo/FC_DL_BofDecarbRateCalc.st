(*
  Component : FC_DL_BofDecarbRateCalc
  Category  : DL_Algo ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 脱碳速率一阶指数衰减模型：dC/dt = -k·C。由当前碳与目标碳反算吹炼剩余时间。
              反算不用 LN/EXP（避免内建跨平台差异），改用定步长离散推进 + EXIT 早退，
              步长自适应：若 k·dt > 0.5 则把 dt 压到 0.5/k 保证离散稳定（步长上限约束）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 碳含量 [%]，速率常数 k [1/min]，步长 dt [min]，剩余时间 = 步数 × dt [min]。
  典型算例  : fCNowPct=1.00、fCTargetPct=0.05、fKPerMin=0.06、fDtMin=0.1
              → 每步乘 0.994，推进 50 步（5.0 min）后 C = 1.00×0.994^50 ≈ 0.740
              → 继续推进至 C ≤ 0.05 需约 499 步 → fRemainMin ≈ 49.9 min
              → fRatePctMin = 0.06×1.00 = 0.060 %/min（当拍速率）
  边界安全  : k 正域闸（防零速率死循环）、dt 正域闸、步数上限 600 兜底（R6 防死循环）；
              三集合并集非有限双判；未达目标时置 bNotReach（信息级，不置故障）。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_BofDecarbRateCalc : BOOL
VAR_INPUT
    fCNowPct    : LREAL := 1.00;     // 当前熔池碳含量 [%] / Current bath carbon content
    fCTargetPct : LREAL := 0.05;     // 目标终点碳含量 [%] / Target end-point carbon
    fKPerMin    : LREAL := 0.06;     // 脱碳速率常数 k [1/min] / Decarburisation rate constant
    fDtMin      : LREAL := 0.1;      // 离散推进步长 [min] / Integration step
    fEps        : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fRemainMin  : LREAL;             // 剩余吹炼时间 [min] / Remaining blowing time
    fRatePctMin : LREAL;             // 当拍脱碳速率 [%/min] / Instantaneous decarb rate
    fFinalCPct  : LREAL;             // 推进终点碳含量 [%] / Terminating carbon content
    nSteps      : INT;               // 实际推进步数 [步] / Number of integration steps
    bReached    : BOOL;             // 是否在步数上限内达标 [-] / Target reached within step limit
    bValid      : BOOL;             // 结果有效回执 [-] / Result validity receipt
    bBadInput   : BOOL;             // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId      : UINT;             // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bNaN     : BOOL;   // 入参 NaN 集合判据 [-] / NaN detection
    _bInf     : BOOL;   // 入参 Inf 集合判据 [-] / Inf detection
    _bFin     : BOOL;   // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL;   // 入参域闸 [-] / Input domain gate
    _fDt      : LREAL;  // 稳定化后的实际步长 [min] / Stabilised step
    _fC       : LREAL;  // 推进中的碳含量 [%] / Running carbon content
    _fRemain  : LREAL;  // 剩余时间中间量 [min] / Intermediate remaining time
    _fRate    : LREAL;  // 速率中间量 [%/min] / Intermediate rate
    _i        : INT;    // 推进循环索引 [步] / Integration loop index
    _nSteps   : INT;    // 推进步数中间量 [步] / Intermediate step count
    _bReached : BOOL;   // 达标中间标志 [-] / Intermediate reached flag
    _bOutFin  : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_BDR_MAXSTEP : INT := 600;      // 推进步数上限 [步] / Maximum integration steps
    DL_BDR_MAXDT   : LREAL := 0.5;    // 单步衰减因子上限（k·dt ≤ 0.5）[-] / Maximum per-step decay
END_VAR

(* 段 1 · 入参非有限闸：显式枚举全部 5 个浮点入参 *)
_bNaN := (fCNowPct <> fCNowPct) OR (fCTargetPct <> fCTargetPct) OR (fKPerMin <> fKPerMin)
         OR (fDtMin <> fDtMin) OR (fEps <> fEps);
_bInf := ((fCNowPct - fCNowPct) <> (fCNowPct - fCNowPct))
         OR ((fCTargetPct - fCTargetPct) <> (fCTargetPct - fCTargetPct))
         OR ((fKPerMin - fKPerMin) <> (fKPerMin - fKPerMin))
         OR ((fDtMin - fDtMin) <> (fDtMin - fDtMin))
         OR ((fEps - fEps) <> (fEps - fEps));
_bFin := (NOT _bNaN) AND (NOT _bInf);
_bDom := (fCNowPct >= 0.0) AND (fCTargetPct >= 0.0) AND (fCTargetPct < fCNowPct)
         AND (fKPerMin > fEps)            // 速率常数正域（零速率将永不达标）
         AND (fDtMin > fEps);             // 步长正域（防零步长死循环）

(* 段 2 · 主算式：定步长离散推进（仅正向递增索引） *)
_nSteps   := 0;
_fC       := 0.0;
_fRemain  := 0.0;
_fRate    := 0.0;
_bReached := FALSE;
_fDt      := 0.0;
IF _bFin AND _bDom THEN
    _fC  := fCNowPct;
    _fDt := fDtMin;
    (* 稳定性约束：k·dt ≤ 0.5，超出则压步长（防离散化振荡与负碳） *)
    IF (fKPerMin * _fDt) > DL_BDR_MAXDT THEN
        _fDt := DL_BDR_MAXDT / fKPerMin;      // 分母已过正域闸
    END_IF
    _fRate := fKPerMin * fCNowPct;            // 当拍速率 [%/min]
    FOR _i := 1 TO DL_BDR_MAXSTEP DO
        IF _fC <= fCTargetPct THEN
            EXIT;                             // 达标早退，_i 不再计入
        END_IF
        _fC := _fC - fKPerMin * _fC * _fDt;   // 一阶衰减离散一步
        IF _fC < 0.0 THEN
            _fC := 0.0;                       // 负碳夹底（物理不可达）
        END_IF
        _nSteps := _nSteps + 1;
    END_FOR
    _fRemain  := INT_TO_LREAL(_nSteps) * _fDt;   // 剩余时间 [min]
    _bReached := (_fC <= fCTargetPct) OR ((fCNowPct - fCTargetPct) <= fEps);
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fRemain <> _fRemain) OR (_fRate <> _fRate) OR (_fC <> _fC)))
            AND (NOT (((_fRemain - _fRemain) <> (_fRemain - _fRemain))
                  OR ((_fRate - _fRate) <> (_fRate - _fRate))
                  OR ((_fC - _fC) <> (_fC - _fC))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fRemainMin  := _fRemain;
    fRatePctMin := _fRate;
    fFinalCPct  := _fC;
    nSteps      := _nSteps;
    bReached    := _bReached;             // 未达标为信息级（步数上限兜底），不置故障
    bValid      := TRUE;
ELSE
    fRemainMin  := 0.0;                   // 故障安全侧：实值改写 0.0
    fRatePctMin := 0.0;
    fFinalCPct  := 0.0;
    nSteps      := 0;
    bReached    := FALSE;
    bValid      := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_BofDecarbRateCalc := bValid;
END_FUNCTION
