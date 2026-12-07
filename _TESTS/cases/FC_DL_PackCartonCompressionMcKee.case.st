PROGRAM TC_FC_DL_PackCartonCompressionMcKee
VAR
    r : BOOL;
    fBctN_o : REAL;
    fSafety_o : REAL;
    bPass_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PackCartonCompressionMcKee(fEctKnm := 1.0, fThickMm := 1.0, fPerimMm := 1.0, fStackLoadN := 1.0, fBctN => fBctN_o, fSafety => fSafety_o, bPass => bPass_o, bOk => bOk_o);
END_PROGRAM
