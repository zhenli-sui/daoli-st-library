PROGRAM TC_FC_DL_CeramicSprayDryerHeatDemand
VAR
    r : BOOL;
    rEvapKgH_o : REAL;
    rDryKgH_o : REAL;
    rHeatKw_o : REAL;
    bFeasible_o : BOOL;
END_VAR
r := FC_DL_CeramicSprayDryerHeatDemand(rSlurryKgH := 1.0, rWetIn := 1.0, rWetOut := 1.0, rTinC := 1.0, rToutC := 1.0, rEff := 1.0, rEvapKgH => rEvapKgH_o, rDryKgH => rDryKgH_o, rHeatKw => rHeatKw_o, bFeasible => bFeasible_o);
END_PROGRAM
