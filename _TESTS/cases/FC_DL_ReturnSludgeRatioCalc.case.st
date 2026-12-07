PROGRAM TC_FC_DL_ReturnSludgeRatioCalc
VAR
    r : BOOL;
    fR_o : REAL;
    fRPump_o : REAL;
    fSolidLoad_o : REAL;
    nTier_o : INT;
    bClamp_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_ReturnSludgeRatioCalc(fQ := 1.0, fMlss := 1.0, fRss := 1.0, fRMin := 1.0, fRMax := 1.0, fR => fR_o, fRPump => fRPump_o, fSolidLoad => fSolidLoad_o, nTier => nTier_o, bClamp => bClamp_o, bOk => bOk_o);
END_PROGRAM
