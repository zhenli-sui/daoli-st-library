PROGRAM TC_FC_DL_CeramicPolishingHeadWear
VAR
    r : BOOL;
    rWearPct_o : REAL;
    rRemainM2_o : REAL;
    bWarn_o : BOOL;
    bExpired_o : BOOL;
END_VAR
r := FC_DL_CeramicPolishingHeadWear(rAreaDoneM2 := 1.0, rAreaLifeM2 := 1.0, rWarnPct := 1.0, rWearPct => rWearPct_o, rRemainM2 => rRemainM2_o, bWarn => bWarn_o, bExpired => bExpired_o);
END_PROGRAM
