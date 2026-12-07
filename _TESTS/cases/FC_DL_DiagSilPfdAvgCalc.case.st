PROGRAM TC_FC_DL_DiagSilPfdAvgCalc
VAR
    r : BOOL;
    fPfdAvg_o : REAL;
    iSilLevel_o : INT;
    fRrf_o : REAL;
    fCcfShare_o : REAL;
    bBetaDominant_o : BOOL;
END_VAR
r := FC_DL_DiagSilPfdAvgCalc(fLambdaDuPerH := 1.0, fProofIntervalH := 1.0, fMtthH := 1.0, fBetaFactor := 1.0, iVotingCode := 1, fPfdAvg => fPfdAvg_o, iSilLevel => iSilLevel_o, fRrf => fRrf_o, fCcfShare => fCcfShare_o, bBetaDominant => bBetaDominant_o);
END_PROGRAM
