PROGRAM TC_FC_DL_PharmaAsepticVialWashRinseCalc
VAR
    r : BOOL;
    rVolPerVial_o : REAL;
    rAreaCm2_o : REAL;
    rMlPerCm2_o : REAL;
    bAdequate_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticVialWashRinseCalc(rFlowMlMin := 1.0, rVialRatePpm := 1.0, rVialDiaMm := 1.0, rVialHeightMm := 1.0, rMinMlPerCm2 := 1.0, rVolPerVial => rVolPerVial_o, rAreaCm2 => rAreaCm2_o, rMlPerCm2 => rMlPerCm2_o, bAdequate => bAdequate_o, bBad => bBad_o);
END_PROGRAM
