PROGRAM TC_FC_DL_NitrificationAlkalinityDemand
VAR
    r : BOOL;
    fAlkCons_o : REAL;
    fAlkRec_o : REAL;
    fAlkNet_o : REAL;
    fAlkOut_o : REAL;
    fAlkGap_o : REAL;
    nTier_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_NitrificationAlkalinityDemand(fQ := 1.0, fNh4In := 1.0, fNh4Out := 1.0, fNo3In := 1.0, fNo3Out := 1.0, fAlkIn := 1.0, fAlkMin := 1.0, fAlkCons => fAlkCons_o, fAlkRec => fAlkRec_o, fAlkNet => fAlkNet_o, fAlkOut => fAlkOut_o, fAlkGap => fAlkGap_o, nTier => nTier_o, bOk => bOk_o);
END_PROGRAM
