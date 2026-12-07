PROGRAM TC_FC_DL_AirveyorSolidsRateCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rSolidsFlow_o : REAL;
    rSolidsRate_o : REAL;
    rSolidsGasRatio_o : REAL;
    bRatioHigh_o : BOOL;
    bCycleDev_o : BOOL;
END_VAR
r := FC_DL_AirveyorSolidsRateCalc(rCycleMass := 1.0, rCycleTime := 1.0, rAirFlowN := 1.0, rAirDensity := 1.0, rCycleTimeMin := 1.0, rDevTol := 1.0, bValid => bValid_o, rSolidsFlow => rSolidsFlow_o, rSolidsRate => rSolidsRate_o, rSolidsGasRatio => rSolidsGasRatio_o, bRatioHigh => bRatioHigh_o, bCycleDev => bCycleDev_o);
END_PROGRAM
