PROGRAM TC_FC_DL_ValveHysteresisDiag
VAR
    r : BOOL;
    rHystPct_o : REAL;
    bOutOfSpec_o : BOOL;
    rGapRawPct_o : REAL;
    rSeverity_o : REAL;
END_VAR
r := FC_DL_ValveHysteresisDiag(rUpPct := 1.0, rDownPct := 1.0, rSpanPct := 1.0, rLimitPct := 1.0, rHystPct => rHystPct_o, bOutOfSpec => bOutOfSpec_o, rGapRawPct => rGapRawPct_o, rSeverity => rSeverity_o);
END_PROGRAM
