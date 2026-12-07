PROGRAM TC_FC_DL_PharmaTabletFriability
VAR
    r : BOOL;
    rFriPct_o : REAL;
    bFriOk_o : BOOL;
    bHardOk_o : BOOL;
    bBrokenOk_o : BOOL;
    bPass_o : BOOL;
    bDataBad_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PharmaTabletFriability(rM0 := 1.0, rM1 := 1.0, rHardness := 1.0, rFriLimit := 1.0, rHardLo := 1.0, rHardHi := 1.0, nBroken := 1, rFriPct => rFriPct_o, bFriOk => bFriOk_o, bHardOk => bHardOk_o, bBrokenOk => bBrokenOk_o, bPass => bPass_o, bDataBad => bDataBad_o, bValid => bValid_o);
END_PROGRAM
