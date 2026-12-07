PROGRAM TC_FC_DL_CementPackerBagWeightDevCalc
VAR
    r : BOOL;
    fMeanKg_o : REAL;
    fStdKg_o : REAL;
    fDevPct_o : REAL;
    fTolKg_o : REAL;
    bMeanShort_o : BOOL;
    bSingleShort_o : BOOL;
    bLotOk_o : BOOL;
END_VAR
r := FC_DL_CementPackerBagWeightDevCalc(fSetKg := 1.0, nCount := 1, fSumKg := 1.0, fSumSqKg := 1.0, fMinKg := 1.0, fMaxKg := 1.0, fMeanKg => fMeanKg_o, fStdKg => fStdKg_o, fDevPct => fDevPct_o, fTolKg => fTolKg_o, bMeanShort => bMeanShort_o, bSingleShort => bSingleShort_o, bLotOk => bLotOk_o);
END_PROGRAM
