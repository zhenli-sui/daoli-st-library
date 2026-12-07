PROGRAM TC_FC_DL_CementClinkerSiloBlendCalc
VAR
    r : BOOL;
    fRatioA_o : REAL;
    fBlendC3s_o : REAL;
    fRunHours_o : REAL;
    bFeasible_o : BOOL;
    iBlendClass_o : INT;
END_VAR
r := FC_DL_CementClinkerSiloBlendCalc(fSiloAT := 1.0, fSiloAC3s := 1.0, fSiloBT := 1.0, fSiloBC3s := 1.0, fTargetC3s := 1.0, fDemandTph := 1.0, fRatioA => fRatioA_o, fBlendC3s => fBlendC3s_o, fRunHours => fRunHours_o, bFeasible => bFeasible_o, iBlendClass => iBlendClass_o);
END_PROGRAM
