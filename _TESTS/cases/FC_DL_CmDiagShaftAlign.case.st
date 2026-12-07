PROGRAM TC_FC_DL_CmDiagShaftAlign
VAR
    r : BOOL;
    rAllowP_o : REAL;
    rAllowA_o : REAL;
    rRatio_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagShaftAlign(rRpm := 1.0, rParMm := 1.0, rAngMm := 1.0, rAllowP => rAllowP_o, rAllowA => rAllowA_o, rRatio => rRatio_o, iTier => iTier_o);
END_PROGRAM
