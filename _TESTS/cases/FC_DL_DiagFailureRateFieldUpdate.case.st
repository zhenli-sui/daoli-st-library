PROGRAM TC_FC_DL_DiagFailureRateFieldUpdate
VAR
    r : REAL;
    rLambdaPost_o : REAL;
    rMtbfPostH_o : REAL;
    rShiftPct_o : REAL;
    bPriorUnsuitable_o : BOOL;
END_VAR
r := FC_DL_DiagFailureRateFieldUpdate(rLambdaPrior := 1.0, tOperH := 1.0, nFailures := 1, rPriorStrength := 1.0, rLambdaPost => rLambdaPost_o, rMtbfPostH => rMtbfPostH_o, rShiftPct => rShiftPct_o, bPriorUnsuitable => bPriorUnsuitable_o);
END_PROGRAM
