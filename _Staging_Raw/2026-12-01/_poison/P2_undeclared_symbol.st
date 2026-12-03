FUNCTION_BLOCK FB_DL_P2
VAR_INPUT
 fIn : LREAL; // 输入 input
END_VAR
VAR_OUTPUT
 fOut : LREAL; // 输出 output
END_VAR
fOut := _fGhost * fIn; // 未声明符号 undeclared
END_FUNCTION_BLOCK
