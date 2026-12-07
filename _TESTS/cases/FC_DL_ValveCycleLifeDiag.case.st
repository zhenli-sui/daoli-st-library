PROGRAM TC_FC_DL_ValveCycleLifeDiag
VAR
    r : BOOL;
    rUsedPct_o : REAL;
    nRemain_o : DINT;
    bWarn_o : BOOL;
    bExpired_o : BOOL;
END_VAR
r := FC_DL_ValveCycleLifeDiag(nCycles := 1, nRated := 1, rWarnPct := 1.0, rUsedPct => rUsedPct_o, nRemain => nRemain_o, bWarn => bWarn_o, bExpired => bExpired_o);
END_PROGRAM
