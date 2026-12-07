PROGRAM TC_FC_DL_ModbusMaskWriteApply
VAR
    r : BOOL;
    nResult_o : INT;
    bMaskConsistent_o : BOOL;
    nIgnoredBits_o : INT;
    nChangedBits_o : INT;
    bNoOp_o : BOOL;
END_VAR
r := FC_DL_ModbusMaskWriteApply(nCur := 1, nAndMsk := 1, nOrMsk := 1, nResult => nResult_o, bMaskConsistent => bMaskConsistent_o, nIgnoredBits => nIgnoredBits_o, nChangedBits => nChangedBits_o, bNoOp => bNoOp_o);
END_PROGRAM
