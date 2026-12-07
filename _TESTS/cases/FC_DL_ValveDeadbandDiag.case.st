PROGRAM TC_FC_DL_ValveDeadbandDiag
VAR
    r : BOOL;
    rDeadbandPct_o : REAL;
    bOutOfSpec_o : BOOL;
    rCenterPct_o : REAL;
END_VAR
r := FC_DL_ValveDeadbandDiag(rTurnUpPct := 1.0, rTurnDownPct := 1.0, rLimitPct := 1.0, rDeadbandPct => rDeadbandPct_o, bOutOfSpec => bOutOfSpec_o, rCenterPct => rCenterPct_o);
END_PROGRAM
