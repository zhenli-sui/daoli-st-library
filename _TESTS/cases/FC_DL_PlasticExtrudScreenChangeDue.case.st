PROGRAM TC_FC_DL_PlasticExtrudScreenChangeDue
VAR
    r : BOOL;
    nReason_o : INT;
    rMarginPct_o : REAL;
END_VAR
r := FC_DL_PlasticExtrudScreenChangeDue(rDpMpa := 1.0, rDpLimitMpa := 1.0, rMassKg := 1.0, rMassLimitKg := 1.0, rRunH := 1.0, rRunLimitH := 1.0, nReason => nReason_o, rMarginPct => rMarginPct_o);
END_PROGRAM
