(* 负向对照 N6：REAL 直穿出口的合法语法（R19 盲区对照，期望 L2 PASS = 闸固有盲区留存）
   本件不入库，仅证明「L2 全绿 ≠ 安全」，故 R19 出口闸必须单独人工过 *)
FUNCTION_BLOCK FB_NEG3_NaNPassThrough
VAR_INPUT
    fIn : REAL;    // 输入 input
END_VAR
VAR_OUTPUT
    fOut : REAL;   // 输出 output
END_VAR
fOut := fIn;
END_FUNCTION_BLOCK
