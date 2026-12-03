(* NEGATIVE CONTROL 样本 —— 仅供闸验证，非交付物 *)
FUNCTION_BLOCK FB_NEG_NaNPass
VAR_INPUT
    fIn : LREAL; // 输入 input
END_VAR
VAR_OUTPUT
    fOut : LREAL; // 输出 output
    bValid : BOOL; // 有效 valid
END_VAR
fOut := fIn;        // 直穿，无 (x<>x) 双判
bValid := TRUE;
END_FUNCTION_BLOCK
