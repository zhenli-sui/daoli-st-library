PROGRAM TC_FC_DL_PlasScrewRecoveryCheck
VAR
    r : BOOL;
    rNeedKgh_o : REAL;
    rMargin_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasScrewRecoveryCheck(rShotG := 1.0, rCycleS := 1.0, rCapacityKgh := 1.0, rNeedKgh => rNeedKgh_o, rMargin => rMargin_o, iTier => iTier_o);
END_PROGRAM
