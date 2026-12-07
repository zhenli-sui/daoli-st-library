PROGRAM TC_FC_DL_PlasticExtrudGearPumpMatch
VAR
    r : REAL;
    rLoadPct_o : REAL;
    bSaturated_o : BOOL;
END_VAR
r := FC_DL_PlasticExtrudGearPumpMatch(rTargetKgH := 1.0, rDispCm3Rev := 1.0, rDensityGcm3 := 1.0, rVolEff := 1.0, rRpmMax := 1.0, rLoadPct => rLoadPct_o, bSaturated => bSaturated_o);
END_PROGRAM
