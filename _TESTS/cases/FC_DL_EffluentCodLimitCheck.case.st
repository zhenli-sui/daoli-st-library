PROGRAM TC_FC_DL_EffluentCodLimitCheck
VAR
    r : BOOL;
    fCodMargin_o : REAL;
    fNh3Margin_o : REAL;
    fTpMargin_o : REAL;
    fMinMargin_o : REAL;
    nWorstItem_o : INT;
    fHoursToLimit_o : REAL;
    nTier_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_EffluentCodLimitCheck(fCod := 1.0, fNh3 := 1.0, fTp := 1.0, fCodLim := 1.0, fNh3Lim := 1.0, fTpLim := 1.0, fCodRate := 1.0, fCodMargin => fCodMargin_o, fNh3Margin => fNh3Margin_o, fTpMargin => fTpMargin_o, fMinMargin => fMinMargin_o, nWorstItem => nWorstItem_o, fHoursToLimit => fHoursToLimit_o, nTier => nTier_o, bOk => bOk_o);
END_PROGRAM
