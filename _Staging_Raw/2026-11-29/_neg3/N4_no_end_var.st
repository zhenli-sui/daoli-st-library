(* 负向对照 N4：缺 END_VAR 期望 E007 *)
FUNCTION_BLOCK FB_NEG3_NoEndVar
VAR_INPUT
    xIn : BOOL;    // 输入 input
VAR_OUTPUT
    xOut : BOOL;    // 输出 output
END_VAR
xOut := xIn;
END_FUNCTION_BLOCK
