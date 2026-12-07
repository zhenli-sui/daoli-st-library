PROGRAM TC_FC_DL_DiagSelfTestDurationCalc
VAR
    r : REAL;
    rTotalMs_o : REAL;
    rMarginMs_o : REAL;
    rCutAvailMs_o : REAL;
    nVerdict_o : INT;
    bNeedTaktChange_o : BOOL;
END_VAR
r := FC_DL_DiagSelfTestDurationCalc(aDurationMs := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aCanCut := [TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE], rBudgetMs := 1.0, rTotalMs => rTotalMs_o, rMarginMs => rMarginMs_o, rCutAvailMs => rCutAvailMs_o, nVerdict => nVerdict_o, bNeedTaktChange => bNeedTaktChange_o);
END_PROGRAM
