PROGRAM TC_FC_DL_RareEarthPhaseRatioCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rPhaseRatio_o : REAL;
    rDeviationPct_o : REAL;
    bInBand_o : BOOL;
    nDevLevel_o : INT;
END_VAR
r := FC_DL_RareEarthPhaseRatioCalc(rOrgFlow := 1.0, rAqFlow := 1.0, rRatioSet := 1.0, rTolBand := 1.0, rMinFlow := 1.0, bValid => bValid_o, rPhaseRatio => rPhaseRatio_o, rDeviationPct => rDeviationPct_o, bInBand => bInBand_o, nDevLevel => nDevLevel_o);
END_PROGRAM
