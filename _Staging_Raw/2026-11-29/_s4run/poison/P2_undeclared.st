FUNCTION_BLOCK FB_DL_P2
VAR_INPUT
 xIn : LREAL; // 输入 in
END_VAR
VAR_OUTPUT
 xOut : LREAL; // 输出 out
END_VAR
xOut := cUndeclaredGain * xIn; // 未声明 undeclared
END_FUNCTION_BLOCK
