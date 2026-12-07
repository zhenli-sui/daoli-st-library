PROGRAM TC_FC_DL_PharmaBlendRsdUniformity
VAR
    r : BOOL;
    rMean_o : REAL;
    rSd_o : REAL;
    rRsd_o : REAL;
    rMin_o : REAL;
    rMax_o : REAL;
    nOutlier_o : INT;
    nWorstIdx_o : INT;
    bPass_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PharmaBlendRsdUniformity(aAssay := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nN := 1, rRsdLimit := 1.0, rLo := 1.0, rHi := 1.0, rMean => rMean_o, rSd => rSd_o, rRsd => rRsd_o, rMin => rMin_o, rMax => rMax_o, nOutlier => nOutlier_o, nWorstIdx => nWorstIdx_o, bPass => bPass_o, bValid => bValid_o);
END_PROGRAM
