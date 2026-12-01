FUNCTION_BLOCK FB_DL_P3
VAR_INPUT
 fIn : LREAL; // 输入 input
END_VAR
VAR_OUTPUT
 fOut : LREAL; // 输出 output
END_VAR
IF fIn > 0.0 THEN
 fOut := fIn; // 正 positive
END_FUNCTION_BLOCK
