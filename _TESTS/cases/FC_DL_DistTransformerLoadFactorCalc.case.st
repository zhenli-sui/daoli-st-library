PROGRAM TC_FC_DL_DistTransformerLoadFactorCalc
VAR
    r : REAL;
    rApparentKva_o : REAL;
    rLoadingPct_o : REAL;
    rHotSpotC_o : REAL;
    rTimeToLimitMin_o : REAL;
    bOverload_o : BOOL;
    nThermalLevel_o : INT;
END_VAR
r := FC_DL_DistTransformerLoadFactorCalc(rRatedKva := 1.0, rLoadKw := 1.0, rLoadKvar := 1.0, rAmbientC := 1.0, rTopOilC := 1.0, rLossRatio := 1.0, rApparentKva => rApparentKva_o, rLoadingPct => rLoadingPct_o, rHotSpotC => rHotSpotC_o, rTimeToLimitMin => rTimeToLimitMin_o, bOverload => bOverload_o, nThermalLevel => nThermalLevel_o);
END_PROGRAM
