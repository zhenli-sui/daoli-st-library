PROGRAM TC_FC_DL_PositionerZeroDriftDiag
VAR
    r : BOOL;
    rDriftPct_o : REAL;
    bOutOfTol_o : BOOL;
    rCompCmdPct_o : REAL;
    rRatio_o : REAL;
END_VAR
r := FC_DL_PositionerZeroDriftDiag(rZeroMeanPct := 1.0, rZeroCalPct := 1.0, rTolPct := 1.0, rDriftPct => rDriftPct_o, bOutOfTol => bOutOfTol_o, rCompCmdPct => rCompCmdPct_o, rRatio => rRatio_o);
END_PROGRAM
