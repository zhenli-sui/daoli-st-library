(* 负向对照 N5：单 token 污染 FUNCTION_BLOCK -> FUNTION_BLOCK 期望 E007 *)
FUNTION_BLOCK FB_NEG3_TokenPollution
VAR_INPUT
    xIn : BOOL;    // 输入 input
END_VAR
VAR_OUTPUT
    xOut : BOOL;    // 输出 output
END_VAR
xOut := xIn;
END_FUNCTION_BLOCK
