FUNCTION_BLOCK FB_DL_P5
VAR_INPUT
 fIn : LREAL; // 输入 input
END_VAR
VAR_OUTPUT
 fOut : LREAL; // 输出 output
END_VAR
fOut := fIn +; // 单 token 污染 dangling operator
END_FUNCTION_BLOCK
