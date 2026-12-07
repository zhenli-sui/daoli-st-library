PROGRAM TC_FC_DL_CmDiagFerrographWearIndex
VAR
    r : BOOL;
    rIs_o : REAL;
    rRatio_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagFerrographWearIndex(rAL := 1.0, rAH := 1.0, rIs => rIs_o, rRatio => rRatio_o, iTier => iTier_o);
END_PROGRAM
