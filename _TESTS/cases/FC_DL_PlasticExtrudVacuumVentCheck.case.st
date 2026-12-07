PROGRAM TC_FC_DL_PlasticExtrudVacuumVentCheck
VAR
    r : BOOL;
    bLeakFail_o : BOOL;
    bVolFail_o : BOOL;
END_VAR
r := FC_DL_PlasticExtrudVacuumVentCheck(rVacKpaAbs := 1.0, rVacTargetKpa := 1.0, rLeakKpaMin := 1.0, rLeakLimitKpaMin := 1.0, rVolatPpm := 1.0, rVolatLimitPpm := 1.0, bLeakFail => bLeakFail_o, bVolFail => bVolFail_o);
END_PROGRAM
