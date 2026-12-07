PROGRAM TC_FC_DL_DistCableAmpacityDerateCalc
VAR
    r : REAL;
    rAllowedA_o : REAL;
    rUtilPct_o : REAL;
    bOverload_o : BOOL;
    nLevel_o : INT;
END_VAR
r := FC_DL_DistCableAmpacityDerateCalc(rBaseA := 1.0, rLoadA := 1.0, rKGroup := 1.0, rKTemp := 1.0, rKInstall := 1.0, rKSoil := 1.0, rAllowedA => rAllowedA_o, rUtilPct => rUtilPct_o, bOverload => bOverload_o, nLevel => nLevel_o);
END_PROGRAM
