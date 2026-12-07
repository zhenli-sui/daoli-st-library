(* 负向对照 N2：未声明符号 _bGhost 期望 E048 *)
FUNCTION_BLOCK FB_NEG3_Undeclared
VAR_INPUT
    xIn : BOOL;    // 输入 input
END_VAR
VAR_OUTPUT
    xOut : BOOL;    // 输出 output
END_VAR
_bGhost := xIn;
xOut := _bGhost;
END_FUNCTION_BLOCK
