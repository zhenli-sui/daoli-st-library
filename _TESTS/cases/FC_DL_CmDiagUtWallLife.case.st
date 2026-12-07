PROGRAM TC_FC_DL_CmDiagUtWallLife
VAR
    r : BOOL;
    rLifeY_o : REAL;
    rNextY_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagUtWallLife(rTnow := 1.0, rTmin := 1.0, rRate := 1.0, rLifeY => rLifeY_o, rNextY => rNextY_o, iTier => iTier_o);
END_PROGRAM
