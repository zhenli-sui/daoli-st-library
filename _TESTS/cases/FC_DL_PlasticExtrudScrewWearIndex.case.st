PROGRAM TC_FC_DL_PlasticExtrudScrewWearIndex
VAR
    r : REAL;
    bReplace_o : BOOL;
    rQDropPct_o : REAL;
    rERisePct_o : REAL;
END_VAR
r := FC_DL_PlasticExtrudScrewWearIndex(rOutKgH := 1.0, rScrewRpm := 1.0, rPowerKw := 1.0, rRefKgHPerRpm := 1.0, rRefKwhPerKg := 1.0, rWearLimit := 1.0, bReplace => bReplace_o, rQDropPct => rQDropPct_o, rERisePct => rERisePct_o);
END_PROGRAM
