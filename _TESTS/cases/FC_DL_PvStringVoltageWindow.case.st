PROGRAM TC_FC_DL_PvStringVoltageWindow
VAR
    r : BOOL;
    fVocCold_o : REAL;
    fVmpHot_o : REAL;
    bVocOk_o : BOOL;
    bVmpOk_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PvStringVoltageWindow(nSer := 1, fVocStc := 1.0, fVmpStc := 1.0, fBetaVocPct := 1.0, fBetaVmpPct := 1.0, fTminC := 1.0, fTmaxC := 1.0, fInvMaxV := 1.0, fMpptMinV := 1.0, fVocCold => fVocCold_o, fVmpHot => fVmpHot_o, bVocOk => bVocOk_o, bVmpOk => bVmpOk_o, bOk => bOk_o);
END_PROGRAM
