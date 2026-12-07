PROGRAM TC_FC_DL_PlasClampForceCalc
VAR
    r : BOOL;
    rNeedKn_o : REAL;
    rUtil_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasClampForceCalc(rCavityMpa := 1.0, rAreaCm2 := 1.0, iCavities := 1, rSafety := 1.0, rMachineKn := 1.0, rNeedKn => rNeedKn_o, rUtil => rUtil_o, iTier => iTier_o);
END_PROGRAM
