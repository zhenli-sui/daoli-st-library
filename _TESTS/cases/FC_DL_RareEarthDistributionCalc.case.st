PROGRAM TC_FC_DL_RareEarthDistributionCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rDistRatio_o : REAL;
    rExtractPct_o : REAL;
    rSatRatio_o : REAL;
    bOverSaturated_o : BOOL;
END_VAR
r := FC_DL_RareEarthDistributionCalc(rOrgConc := 1.0, rAqConc := 1.0, rOrgVol := 1.0, rAqVol := 1.0, rSatConc := 1.0, bValid => bValid_o, rDistRatio => rDistRatio_o, rExtractPct => rExtractPct_o, rSatRatio => rSatRatio_o, bOverSaturated => bOverSaturated_o);
END_PROGRAM
