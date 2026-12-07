PROGRAM TC_FC_DL_DiagSafeFailureFractionCalc
VAR
    r : BOOL;
    fSffPct_o : REAL;
    fTotalLambda_o : REAL;
    iMaxSilHft0_o : INT;
    bSffLow_o : BOOL;
END_VAR
r := FC_DL_DiagSafeFailureFractionCalc(fLambdaS := 1.0, fLambdaDd := 1.0, fLambdaDu := 1.0, fSffPct => fSffPct_o, fTotalLambda => fTotalLambda_o, iMaxSilHft0 => iMaxSilHft0_o, bSffLow => bSffLow_o);
END_PROGRAM
