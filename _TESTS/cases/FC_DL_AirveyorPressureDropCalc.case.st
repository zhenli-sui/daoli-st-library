PROGRAM TC_FC_DL_AirveyorPressureDropCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rAirVelocity_o : REAL;
    rPressureDrop_o : REAL;
    rMinVelocity_o : REAL;
    bVelocityLow_o : BOOL;
    bWearRisk_o : BOOL;
    rAirPower_o : REAL;
END_VAR
r := FC_DL_AirveyorPressureDropCalc(rPipeLenH := 1.0, rPipeLenV := 1.0, rPipeDia := 1.0, rBendCount := 1, rSolidsRate := 1.0, rAirFlowN := 1.0, rGasDensity := 1.0, rFrictionCoef := 1.0, bValid => bValid_o, rAirVelocity => rAirVelocity_o, rPressureDrop => rPressureDrop_o, rMinVelocity => rMinVelocity_o, bVelocityLow => bVelocityLow_o, bWearRisk => bWearRisk_o, rAirPower => rAirPower_o);
END_PROGRAM
