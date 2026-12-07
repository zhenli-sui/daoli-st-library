PROGRAM TC_FC_DL_SemiDihpResistivityTempComp
VAR
    r : BOOL;
    fR25_o : REAL;
    bPass_o : BOOL;
    bOverrange_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiDihpResistivityTempComp(fRmeas := 1.0, fTempC := 1.0, fR25 => fR25_o, bPass => bPass_o, bOverrange => bOverrange_o, bOk => bOk_o);
END_PROGRAM
