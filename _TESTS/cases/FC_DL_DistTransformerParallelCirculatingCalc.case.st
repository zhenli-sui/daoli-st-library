PROGRAM TC_FC_DL_DistTransformerParallelCirculatingCalc
VAR
    r : BOOL;
    rShare1Pct_o : REAL;
    rShare2Pct_o : REAL;
    rLoad1Kva_o : REAL;
    rLoad2Kva_o : REAL;
    rCircKva_o : REAL;
    bBothOk_o : BOOL;
    bParallelAllowed_o : BOOL;
END_VAR
r := FC_DL_DistTransformerParallelCirculatingCalc(rS1Kva := 1.0, rUk1Pct := 1.0, rS2Kva := 1.0, rUk2Pct := 1.0, rTotalKva := 1.0, rVKv := 1.0, rRatioDiffPct := 1.0, rShare1Pct => rShare1Pct_o, rShare2Pct => rShare2Pct_o, rLoad1Kva => rLoad1Kva_o, rLoad2Kva => rLoad2Kva_o, rCircKva => rCircKva_o, bBothOk => bBothOk_o, bParallelAllowed => bParallelAllowed_o);
END_PROGRAM
