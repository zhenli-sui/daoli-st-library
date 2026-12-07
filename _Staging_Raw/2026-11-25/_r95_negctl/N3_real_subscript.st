(* ============================================================
   NEGCTL base ｜ v1.0.0 ｜ 2026-11-25
   ============================================================ *)
FUNCTION_BLOCK FB_DL_NegBase
VAR_INPUT
    fIn  : REAL;   // 输入 [V] / Input value
    bSel : BOOL;   // 选择 [-] / Selector
END_VAR
VAR_OUTPUT
    fOut : REAL;   // 输出 [V] / Output value
END_VAR
VAR
    afTab : ARRAY[0..3] OF REAL;  // 表 [-] / Table
    nIdx  : REAL;                 // 索引 [-] / Index
END_VAR
fOut := 0.0;  // 安全侧 / Safe side
IF bSel THEN
    fOut := afTab[nIdx];  // 下标 / Subscript
END_IF
END_FUNCTION_BLOCK
