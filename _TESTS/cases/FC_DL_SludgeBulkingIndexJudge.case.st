PROGRAM TC_FC_DL_SludgeBulkingIndexJudge
VAR
    r : BOOL;
    fSvi_o : REAL;
    nTier_o : INT;
    nCause_o : INT;
    bNutriRatioWarn_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SludgeBulkingIndexJudge(fSv30 := 1.0, fMlss := 1.0, fFm := 1.0, fBodIn := 1.0, fNIn := 1.0, fSvi => fSvi_o, nTier => nTier_o, nCause => nCause_o, bNutriRatioWarn => bNutriRatioWarn_o, bOk => bOk_o);
END_PROGRAM
