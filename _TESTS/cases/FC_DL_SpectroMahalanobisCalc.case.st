PROGRAM TC_FC_DL_SpectroMahalanobisCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rMahalanobis_o : REAL;
    rSpecResidual_o : REAL;
    bOutlier_o : BOOL;
    nOutlierType_o : INT;
    rConfidence_o : REAL;
END_VAR
r := FC_DL_SpectroMahalanobisCalc(0, 0, 0, 0, 1, 1, 1.0, 1.0, bValid_o, rMahalanobis_o, rSpecResidual_o, bOutlier_o, nOutlierType_o, rConfidence_o);
END_PROGRAM
