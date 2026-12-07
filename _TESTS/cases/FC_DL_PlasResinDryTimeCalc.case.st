PROGRAM TC_FC_DL_PlasResinDryTimeCalc
VAR
    r : BOOL;
    rTreqH_o : REAL;
    rGapH_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasResinDryTimeCalc(rMoist0 := 1.0, rMoistEq := 1.0, rMoistTgt := 1.0, rRateK := 1.0, rPlanH := 1.0, rTreqH => rTreqH_o, rGapH => rGapH_o, iTier => iTier_o);
END_PROGRAM
