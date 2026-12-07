PROGRAM TC_FC_DL_DiagCcfBetaFactorCalc
VAR
    r : BOOL;
    fPfdIndep_o : REAL;
    fPfdCcf_o : REAL;
    fCcfShare_o : REAL;
    bThirdChannelUseless_o : BOOL;
    bBetaHigh_o : BOOL;
END_VAR
r := FC_DL_DiagCcfBetaFactorCalc(fBetaFactor := 1.0, fLambdaDuPerH := 1.0, fProofIntervalH := 1.0, fMtthH := 1.0, nChannels := 1, fPfdIndep => fPfdIndep_o, fPfdCcf => fPfdCcf_o, fCcfShare => fCcfShare_o, bThirdChannelUseless => bThirdChannelUseless_o, bBetaHigh => bBetaHigh_o);
END_PROGRAM
