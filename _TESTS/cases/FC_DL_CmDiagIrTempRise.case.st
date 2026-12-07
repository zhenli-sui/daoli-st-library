PROGRAM TC_FC_DL_CmDiagIrTempRise
VAR
    r : BOOL;
    rDt_o : REAL;
    rRatio_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagIrTempRise(rTsurf := 1.0, rTamb := 1.0, rDtAllow := 1.0, rLoad := 1.0, rDt => rDt_o, rRatio => rRatio_o, iTier => iTier_o);
END_PROGRAM
