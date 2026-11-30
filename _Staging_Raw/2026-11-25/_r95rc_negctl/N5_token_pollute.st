(* ============================================================
   DL_Base / FB_DL_NegBase ｜ VERSION: 1.0.0 ｜ 2026-11-25
   功能：负向对照基座（单一合法件，仅用于闸有效性验证）
   Negative control base, a single legal block used only for gate validity
   ============================================================ *)
FUNCTION_BLOCK FB_DL_NegBase
VAR_INPUT
    fIn  : LREAL;  // 输入值 [mm] / Input value
    bSel : BOOL;   // 选择位 [-] / Selector flag
END_VAR
VAR_OUTPUT
    fOut : LREAL;  // 输出值 [mm] / Output value
END_VAR
VAR
    _fTmp : LREAL;  // 暂存值 [-] / Temporary value
END_VAR

METHOD Clamp : LREAL
VAR_INPUT
    fV : LREAL;  // 待夹值 [-] / Value to clamp
END_VAR
Clamp := LIMIT(-100.0, fV, 100.0);
END_METHOD

(* 斜率 = ΔmV / ΔpH，除子为常量非零 ）
_fTmp := fIn;
IF bSel THEN
    fOut := Clamp(fV := _fTmp);
ELSE
    fOut := 0.0;
END_IF
END_FUNCTION_BLOCK
