PROGRAM TC_FC_DL_PackStrapBandCount
VAR
    r : BOOL;
    nBands_o : INT;
    fStrapM_o : REAL;
    bTooHeavy_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PackStrapBandCount(fWeightKg := 1.0, fPerBandKg := 1.0, nMinBands := 1, fBoxLmm := 1.0, fBoxWmm := 1.0, nBands => nBands_o, fStrapM => fStrapM_o, bTooHeavy => bTooHeavy_o, bOk => bOk_o);
END_PROGRAM
