PROGRAM TC_FC_DL_AlarmEventLogCompleteness
VAR
    r : BOOL;
    fPct_o : REAL;
    nGap_o : INT;
    bGap_o : BOOL;
    bOver_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AlarmEventLogCompleteness(nShould := 1, nActual := 1, fLimitPct := 1.0, fPct => fPct_o, nGap => nGap_o, bGap => bGap_o, bOver => bOver_o, bOk => bOk_o);
END_PROGRAM
