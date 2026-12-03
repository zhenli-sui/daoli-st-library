FUNCTION_BLOCK FB_DL_P1
VAR_INPUT
 fIn : LREAL; // 输入 input
END_VAR
VAR_OUTPUT
 fOut : LREAL; // 输出 output
END_VAR
METHOD PROTECTED M_Do : BOOL
VAR_INPUT
 f : LREAL; // 值 value
END_VAR
M_Do := TRUE; // 返回 return
fOut := fIn; // 直通 passthrough
END_FUNCTION_BLOCK
