FUNCTION_BLOCK FB_DL_TestMethod
VAR_INPUT
    fIn : LREAL;    // 输入 / input
END_VAR
METHOD PRIVATE mFoo : LREAL
VAR_INPUT
    fA : LREAL;     // 甲 / a
END_VAR
mFoo := fA;         // 直通 / passthrough
END_FUNCTION_BLOCK
