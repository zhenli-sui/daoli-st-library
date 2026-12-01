FUNCTION_BLOCK FB_DL_P4
VAR_INPUT
 fIn : LREAL; // 输入 input
VAR_OUTPUT
 fOut : LREAL; // 输出 output
END_VAR
fOut := fIn; // 直通 passthrough
END_FUNCTION_BLOCK
