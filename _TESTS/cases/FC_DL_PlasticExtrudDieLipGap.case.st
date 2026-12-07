PROGRAM TC_FC_DL_PlasticExtrudDieLipGap
VAR
    r : REAL;
    bReach_o : BOOL;
    rSwellExtraMm_o : REAL;
END_VAR
r := FC_DL_PlasticExtrudDieLipGap(rTargetThkMm := 1.0, rDieSwellPct := 1.0, rDrawRatio := 1.0, rLipGapMaxMm := 1.0, bReach => bReach_o, rSwellExtraMm => rSwellExtraMm_o);
END_PROGRAM
