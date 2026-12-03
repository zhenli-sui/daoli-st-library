FUNCTION_BLOCK FB_DL_P5
VAR_INPUT
 xIn : LREAL; // 输入 in
END_VAR
VAR_OUTPUT
 xOut : LREAL; // 输出 out
END_VAR
xOut := xIn +* 1.0; // 单 token 污染 polluted token
END_FUNCTION_BLOCK
