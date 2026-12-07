PROGRAM TC_FC_DL_ValveResponseTimeDiag
VAR
    r : BOOL;
    rTauS_o : REAL;
    rT63S_o : REAL;
    bValid_o : BOOL;
    bSlow_o : BOOL;
END_VAR
r := FC_DL_ValveResponseTimeDiag(rYinfPct := 1.0, rY1Pct := 1.0, rY2Pct := 1.0, rT1S := 1.0, rT2S := 1.0, rTauLimS := 1.0, rTauS => rTauS_o, rT63S => rT63S_o, bValid => bValid_o, bSlow => bSlow_o);
END_PROGRAM
