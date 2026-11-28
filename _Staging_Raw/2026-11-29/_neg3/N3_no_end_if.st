(* 负向对照 N3：缺 END_IF 期望 E006 *)
FUNCTION_BLOCK FB_NEG3_NoEndIf
VAR_INPUT
    xIn : BOOL;    // 输入 input
END_VAR
VAR_OUTPUT
    xOut : BOOL;    // 输出 output
END_VAR
IF xIn THEN
    xOut := TRUE;
END_FUNCTION_BLOCK
