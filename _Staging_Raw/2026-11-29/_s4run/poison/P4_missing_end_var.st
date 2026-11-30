FUNCTION_BLOCK FB_DL_P4
VAR_INPUT
 xIn : LREAL; // 输入 in
 xOut : LREAL; // 输出 out
IF xIn > 0.0 THEN
 xOut := xIn; // 正 pos
END_IF
END_FUNCTION_BLOCK
