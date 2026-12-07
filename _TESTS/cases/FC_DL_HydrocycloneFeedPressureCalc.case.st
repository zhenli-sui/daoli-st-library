PROGRAM TC_FC_DL_HydrocycloneFeedPressureCalc
VAR
    r : BOOL;
    fPressNeedKpa_o : REAL;
    fKqEst_o : REAL;
    bNoMargin_o : BOOL;
    bNozzleWorn_o : BOOL;
END_VAR
r := FC_DL_HydrocycloneFeedPressureCalc(fKqFactor := 1.0, fTargetFlowM3h := 1.0, fMeasPressKpa := 1.0, fPumpMarginKpa := 1.0, fPressNeedKpa => fPressNeedKpa_o, fKqEst => fKqEst_o, bNoMargin => bNoMargin_o, bNozzleWorn => bNozzleWorn_o);
END_PROGRAM
