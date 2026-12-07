PROGRAM TC_FC_DL_DistSwitchgearArcFlashEnergyCalc
VAR
    r : REAL;
    rEnergyCalCm2_o : REAL;
    rBoundaryMm_o : REAL;
    nPpeClass_o : INT;
    bDanger_o : BOOL;
END_VAR
r := FC_DL_DistSwitchgearArcFlashEnergyCalc(rFaultKa := 1.0, rGapMm := 1.0, rDistMm := 1.0, rClearS := 1.0, bInBox := TRUE, bGrounded := TRUE, rEnergyCalCm2 => rEnergyCalCm2_o, rBoundaryMm => rBoundaryMm_o, nPpeClass => nPpeClass_o, bDanger => bDanger_o);
END_PROGRAM
