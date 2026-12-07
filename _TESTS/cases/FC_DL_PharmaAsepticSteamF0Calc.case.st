PROGRAM TC_FC_DL_PharmaAsepticSteamF0Calc
VAR
    r : BOOL;
    rF0Out_o : REAL;
    rRate_o : REAL;
    rHoldMin_o : REAL;
    bReached_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticSteamF0Calc(rTempC := 1.0, rDtMin := 1.0, rF0In := 1.0, rF0Target := 1.0, rHoldC := 1.0, rF0Out => rF0Out_o, rRate => rRate_o, rHoldMin => rHoldMin_o, bReached => bReached_o, bBad => bBad_o);
END_PROGRAM
