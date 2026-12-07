PROGRAM TC_FC_DL_DiagMttrConfidenceIntervalCalc
VAR
    r : REAL;
    rMttrGeoH_o : REAL;
    rLowerH_o : REAL;
    rUpperH_o : REAL;
    rWidthRatio_o : REAL;
    bSufficient_o : BOOL;
END_VAR
r := FC_DL_DiagMttrConfidenceIntervalCalc(rLnMeanH := 1.0, rLnSd := 1.0, nSamples := 1, rMttrGeoH => rMttrGeoH_o, rLowerH => rLowerH_o, rUpperH => rUpperH_o, rWidthRatio => rWidthRatio_o, bSufficient => bSufficient_o);
END_PROGRAM
