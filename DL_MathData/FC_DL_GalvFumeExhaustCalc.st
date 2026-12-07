(*
  Component : FC_DL_GalvFumeExhaustCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 酸雾槽边排风量与槽面风速折算：按槽宽 / 槽长 / 罩型（单面或双面）参数化给出排风量
              [m3/h] 与风机档位建议（1~3 档，按档位阈值比较）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 排风量 Q = 3600 × v × A × k_罩型，v [m/s]，A = 槽长 × 槽宽 [m2]，
              k_罩型：单面 1.0 / 双面 2.0；3600 为 m3/s → m3/h。
  典型算例  : fSlotLenM=6.0、fSlotWidthM=1.2、fFaceVelMs=0.5、fHoodSides=2
              → A = 7.2 m2；Q = 3600×0.5×7.2×2 = 25920 m3/h
              → 与 fStage1=10000 / fStage2=20000 比较 → 25920 > 20000 → 3 档
  边界安全  : 槽长 / 槽宽 / 控制风速正域闸（防零面积与零风速退化）；档位阈值必须正且递增；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0、档位给 0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GalvFumeExhaustCalc : BOOL
VAR_INPUT
    fSlotLenM   : LREAL := 6.0;       // 槽长 [m] / Tank length
    fSlotWidthM : LREAL := 1.2;       // 槽宽 [m] / Tank width
    fFaceVelMs  : LREAL := 0.5;       // 槽面控制风速 [m/s] / Capturing face velocity
    fHoodSides  : LREAL := 2.0;       // 罩型：1 单面 / 2 双面 [-] / Hood type factor
    fStage1M3h  : LREAL := 10000.0;   // 风机 1 档阈值 [m3/h] / Fan stage 1 threshold
    fStage2M3h  : LREAL := 20000.0;   // 风机 2 档阈值 [m3/h] / Fan stage 2 threshold
    fEps        : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fAreaM2     : LREAL;              // 槽面面积 [m2] / Tank surface area
    fExhaustM3h : LREAL;              // 建议排风量 [m3/h] / Recommended exhaust flow
    nFanStage   : INT;                // 风机档位建议（0 关 / 1~3）[档] / Fan stage
    bValid      : BOOL;               // 结果有效回执 [-] / Result validity receipt
    bBadInput   : BOOL;               // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId      : UINT;               // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fArea   : LREAL;   // 面积中间量 [m2] / Intermediate area
    _fQ      : LREAL;   // 排风量中间量 [m3/h] / Intermediate exhaust flow
    _nStage  : INT;     // 档位中间量 [档] / Intermediate stage
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GFE_S2H : LREAL := 3600.0;   // m3/s 到 m3/h 系数 [s/h] / Seconds to hours
END_VAR

(* 段 1 · 入参非有限闸（全部 7 个浮点入参） *)
_bFin := (NOT ((fSlotLenM <> fSlotLenM) OR (fSlotWidthM <> fSlotWidthM) OR (fFaceVelMs <> fFaceVelMs)
          OR (fHoodSides <> fHoodSides) OR (fStage1M3h <> fStage1M3h) OR (fStage2M3h <> fStage2M3h)
          OR (fEps <> fEps)))
        AND (NOT (((fSlotLenM - fSlotLenM) <> (fSlotLenM - fSlotLenM))
              OR ((fSlotWidthM - fSlotWidthM) <> (fSlotWidthM - fSlotWidthM))
              OR ((fFaceVelMs - fFaceVelMs) <> (fFaceVelMs - fFaceVelMs))
              OR ((fHoodSides - fHoodSides) <> (fHoodSides - fHoodSides))
              OR ((fStage1M3h - fStage1M3h) <> (fStage1M3h - fStage1M3h))
              OR ((fStage2M3h - fStage2M3h) <> (fStage2M3h - fStage2M3h))
              OR ((fEps - fEps) <> (fEps - fEps))));
(* 罩型只允许 1 或 2（布尔式枚举）；阈值正且递增 *)
_bDom := (fSlotLenM > fEps) AND (fSlotWidthM > fEps) AND (fFaceVelMs > fEps)
         AND ((ABS(fHoodSides - 1.0) < fEps) OR (ABS(fHoodSides - 2.0) < fEps))
         AND (fStage1M3h > fEps) AND (fStage2M3h > fStage1M3h);

(* 段 2 · 主算式 *)
_fArea := 0.0;  _fQ := 0.0;  _nStage := 0;
IF _bFin AND _bDom THEN
    _fArea := fSlotLenM * fSlotWidthM;                                  // 面积 [m2]
    _fQ    := DL_GFE_S2H * fFaceVelMs * _fArea * fHoodSides;            // 排风量 [m3/h]
    IF _fQ >= fStage2M3h THEN
        _nStage := 3;
    ELSIF _fQ >= fStage1M3h THEN
        _nStage := 2;
    ELSE
        _nStage := 1;
    END_IF
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fArea <> _fArea) OR (_fQ <> _fQ)))
            AND (NOT (((_fArea - _fArea) <> (_fArea - _fArea)) OR ((_fQ - _fQ) <> (_fQ - _fQ))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fAreaM2     := _fArea;
    fExhaustM3h := _fQ;
    nFanStage   := _nStage;
    bValid      := TRUE;
ELSE
    fAreaM2     := 0.0;
    fExhaustM3h := 0.0;
    nFanStage   := 0;                 // 故障侧档位 0（停机档）
    bValid      := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GalvFumeExhaustCalc := bValid;
END_FUNCTION
