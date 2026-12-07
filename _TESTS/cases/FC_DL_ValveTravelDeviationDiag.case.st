PROGRAM TC_FC_DL_ValveTravelDeviationDiag
VAR
    r : BOOL;
    rDevPct_o : REAL;
    bOverLimit_o : BOOL;
    bConfirmed_o : BOOL;
    rMaxAbsPct_o : REAL;
END_VAR
r := FC_DL_ValveTravelDeviationDiag(rCmdPct := 1.0, rFbPct := 1.0, rDevLimPct := 1.0, nDevCycles := 1, nConfirmCycles := 1, rDevPct => rDevPct_o, bOverLimit => bOverLimit_o, bConfirmed => bConfirmed_o, rMaxAbsPct => rMaxAbsPct_o);
END_PROGRAM
