PROGRAM TC_FC_DL_CncMillingRateCalc
VAR
    r : BOOL;
    fMrr_o : REAL;
    fFz_o : REAL;
    fAeRatioPct_o : REAL;
    bOverEngage_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_CncMillingRateCalc(fAe := 1.0, fAp := 1.0, fVf := 1.0, fRpm := 1.0, nTeeth := 1, fDiaMm := 1.0, fMrr => fMrr_o, fFz => fFz_o, fAeRatioPct => fAeRatioPct_o, bOverEngage => bOverEngage_o, bOk => bOk_o);
END_PROGRAM
