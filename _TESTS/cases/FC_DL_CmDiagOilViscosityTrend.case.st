PROGRAM TC_FC_DL_CmDiagOilViscosityTrend
VAR
    r : BOOL;
    rDev_o : REAL;
    iTier_o : INT;
    bThicken_o : BOOL;
END_VAR
r := FC_DL_CmDiagOilViscosityTrend(rVbase := 1.0, rVnow := 1.0, rDev => rDev_o, iTier => iTier_o, bThicken => bThicken_o);
END_PROGRAM
