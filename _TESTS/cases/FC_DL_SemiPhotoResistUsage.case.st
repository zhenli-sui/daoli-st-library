PROGRAM TC_FC_DL_SemiPhotoResistUsage
VAR
    r : BOOL;
    fVolMl_o : REAL;
    fPerWaferMl_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiPhotoResistUsage(nWafers := 1, fAreaCm2 := 1.0, fThickUm := 1.0, fSolidPct := 1.0, fVolMl => fVolMl_o, fPerWaferMl => fPerWaferMl_o, bOk => bOk_o);
END_PROGRAM
