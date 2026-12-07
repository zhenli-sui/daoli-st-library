PROGRAM TC_FC_DL_DiagMaintenanceEffectivenessTrend
VAR
    r : INT;
    rSlope_o : REAL;
    rIntercept_o : REAL;
    rMeanPct_o : REAL;
    nTrend_o : INT;
    bIneffective_o : BOOL;
END_VAR
r := FC_DL_DiagMaintenanceEffectivenessTrend(aRate := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], rSlope => rSlope_o, rIntercept => rIntercept_o, rMeanPct => rMeanPct_o, nTrend => nTrend_o, bIneffective => bIneffective_o);
END_PROGRAM
