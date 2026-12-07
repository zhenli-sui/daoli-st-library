PROGRAM TC_FC_DL_AgriCo2EnrichDose
VAR
    r : BOOL;
    fBuildKg_o : REAL;
    fLeakKgH_o : REAL;
    fDoseKgH_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriCo2EnrichDose(fVolM3 := 1.0, fAch := 1.0, fTargetPpm := 1.0, fAmbPpm := 1.0, fUptakeKgH := 1.0, fBuildKg => fBuildKg_o, fLeakKgH => fLeakKgH_o, fDoseKgH => fDoseKgH_o, bOk => bOk_o);
END_PROGRAM
