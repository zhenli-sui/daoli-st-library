PROGRAM TC_FC_DL_PlasGateFreezeTimeCalc
VAR
    r : BOOL;
    rTfreeze_o : REAL;
    rRatio_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasGateFreezeTimeCalc(rGateTmm := 1.0, rAlpha := 1.0, rMeltC := 1.0, rMoldC := 1.0, rEjectC := 1.0, rHoldS := 1.0, rTfreeze => rTfreeze_o, rRatio => rRatio_o, iTier => iTier_o);
END_PROGRAM
