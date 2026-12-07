PROGRAM TC_FC_DL_CmDiagGreaseLife
VAR
    r : BOOL;
    rLifeH_o : REAL;
    rRatio_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagGreaseLife(rLbase := 1.0, rTref := 1.0, rTwork := 1.0, rFactor := 1.0, rLifeH => rLifeH_o, rRatio => rRatio_o, iTier => iTier_o);
END_PROGRAM
