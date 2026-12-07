PROGRAM TC_FC_DL_PharmaFillWeightReject
VAR
    r : BOOL;
    rDevPct_o : REAL;
    nDir_o : INT;
    bReject_o : BOOL;
    bWarn_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PharmaFillWeightReject(rTarget := 1.0, rActual := 1.0, rTolPct := 1.0, rWarnPct := 1.0, nTrendN := 1, bEnable := TRUE, rDevPct => rDevPct_o, nDir => nDir_o, bReject => bReject_o, bWarn => bWarn_o, bValid => bValid_o);
END_PROGRAM
