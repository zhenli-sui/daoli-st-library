PROGRAM TC_FC_DL_CeramicKilnO2ExcessAir
VAR
    r : BOOL;
    rLambda_o : REAL;
    bValid_o : BOOL;
    bInBand_o : BOOL;
    rAirExcessPct_o : REAL;
END_VAR
r := FC_DL_CeramicKilnO2ExcessAir(rO2Pct := 1.0, rLamLo := 1.0, rLamHi := 1.0, rLambda => rLambda_o, bValid => bValid_o, bInBand => bInBand_o, rAirExcessPct => rAirExcessPct_o);
END_PROGRAM
