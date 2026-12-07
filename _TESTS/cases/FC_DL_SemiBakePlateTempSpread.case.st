PROGRAM TC_FC_DL_SemiBakePlateTempSpread
VAR
    r : BOOL;
    fRange_o : REAL;
    fMean_o : REAL;
    fSigma_o : REAL;
    bUniform_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiBakePlateTempSpread(nPts := 1, aTemp := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], fRangeLim := 1.0, fRange => fRange_o, fMean => fMean_o, fSigma => fSigma_o, bUniform => bUniform_o, bOk => bOk_o);
END_PROGRAM
