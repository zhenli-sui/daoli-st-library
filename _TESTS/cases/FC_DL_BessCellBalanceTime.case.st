PROGRAM TC_FC_DL_BessCellBalanceTime
VAR
    r : BOOL;
    fDeltaAh_o : REAL;
    fHours_o : REAL;
    bTooLong_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_BessCellBalanceTime(fCapAh := 1.0, fSocMaxPct := 1.0, fSocMinPct := 1.0, fBalA := 1.0, fBalEffPct := 1.0, fDeltaAh => fDeltaAh_o, fHours => fHours_o, bTooLong => bTooLong_o, bOk => bOk_o);
END_PROGRAM
