(* 负向对照 N1：缺 END_METHOD 期望 E007 *)
FUNCTION_BLOCK FB_NEG3_NoEndMethod
VAR_INPUT
    xIn : BOOL;    // 输入 input
END_VAR
METHOD Foo : BOOL
VAR_INPUT
    xA : BOOL;    // 甲 a
END_VAR
Foo := xA;
END_FUNCTION_BLOCK
