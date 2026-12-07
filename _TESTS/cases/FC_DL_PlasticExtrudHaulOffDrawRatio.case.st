PROGRAM TC_FC_DL_PlasticExtrudHaulOffDrawRatio
VAR
    r : REAL;
    rVDueMpm_o : REAL;
    bDrHigh_o : BOOL;
END_VAR
r := FC_DL_PlasticExtrudHaulOffDrawRatio(rOutKgH := 1.0, rDensityGcm3 := 1.0, rDieWidthMm := 1.0, rLipGapMm := 1.0, rHaulMpm := 1.0, rVDueMpm => rVDueMpm_o, bDrHigh => bDrHigh_o);
END_PROGRAM
