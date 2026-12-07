PROGRAM TC_FC_DL_AgriTmrRationMix
VAR
    r : BOOL;
    fWetAkg_o : REAL;
    fWetBkg_o : REAL;
    fWetCkg_o : REAL;
    fWetTotalKg_o : REAL;
    bSumOk_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriTmrRationMix(fDmNeedKg := 1.0, nHeads := 1, fDmAPct := 1.0, fInclAPct := 1.0, fDmBPct := 1.0, fInclBPct := 1.0, fDmCPct := 1.0, fInclCPct := 1.0, fWetAkg => fWetAkg_o, fWetBkg => fWetBkg_o, fWetCkg => fWetCkg_o, fWetTotalKg => fWetTotalKg_o, bSumOk => bSumOk_o, bOk => bOk_o);
END_PROGRAM
