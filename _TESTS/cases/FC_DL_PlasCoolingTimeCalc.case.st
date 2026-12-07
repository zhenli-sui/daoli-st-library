PROGRAM TC_FC_DL_PlasCoolingTimeCalc
VAR
    r : BOOL;
    rTcool_o : REAL;
    rShare_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasCoolingTimeCalc(rWallMm := 1.0, rAlpha := 1.0, rMeltC := 1.0, rMoldC := 1.0, rEjectC := 1.0, rCycleS := 1.0, rTcool => rTcool_o, rShare => rShare_o, iTier => iTier_o);
END_PROGRAM
