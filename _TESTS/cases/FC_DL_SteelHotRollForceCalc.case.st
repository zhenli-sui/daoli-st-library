PROGRAM TC_FC_DL_SteelHotRollForceCalc
VAR
    r : BOOL;
    rForceMn_o : REAL;
    rTorqueMNm_o : REAL;
    rUtil_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelHotRollForceCalc(rSigmaMpa := 1.0, rWidthMm := 1.0, rRollR := 1.0, rDraftM := 1.0, rHmeanM := 1.0, rFmaxKn := 1.0, rForceMn => rForceMn_o, rTorqueMNm => rTorqueMNm_o, rUtil => rUtil_o, iTier => iTier_o);
END_PROGRAM
