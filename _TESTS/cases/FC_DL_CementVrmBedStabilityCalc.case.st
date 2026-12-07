PROGRAM TC_FC_DL_CementVrmBedStabilityCalc
VAR
    r : BOOL;
    fScore_o : REAL;
    fPressRecMpa_o : REAL;
    fDpDevPct_o : REAL;
    bBedLow_o : BOOL;
    bBedHigh_o : BOOL;
    bUnstable_o : BOOL;
END_VAR
r := FC_DL_CementVrmBedStabilityCalc(fMillDpKpa := 1.0, fDpRefKpa := 1.0, fAirFlowM3h := 1.0, fAirRefM3h := 1.0, fPressRefMpa := 1.0, fPressMinMpa := 1.0, fPressMaxMpa := 1.0, fScore => fScore_o, fPressRecMpa => fPressRecMpa_o, fDpDevPct => fDpDevPct_o, bBedLow => bBedLow_o, bBedHigh => bBedHigh_o, bUnstable => bUnstable_o);
END_PROGRAM
