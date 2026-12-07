PROGRAM TC_FC_DL_PvModuleTempDerate
VAR
    r : BOOL;
    fTc_o : REAL;
    fDerate_o : REAL;
    bHot_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PvModuleTempDerate(fTa := 1.0, fG := 1.0, fNoct := 1.0, fGammaPct := 1.0, fTc => fTc_o, fDerate => fDerate_o, bHot => bHot_o, bOk => bOk_o);
END_PROGRAM
