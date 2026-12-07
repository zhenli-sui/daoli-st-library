PROGRAM TC_FC_DL_MethanolRefluxRatioCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rRefluxRatio_o : REAL;
    rRmin_o : REAL;
    rRatioToMin_o : REAL;
    bOverReflux_o : BOOL;
    bUnderReflux_o : BOOL;
    rTheoStages_o : REAL;
END_VAR
r := FC_DL_MethanolRefluxRatioCalc(rRefluxFlow := 1.0, rDistillateFlow := 1.0, rFeedFlow := 1.0, rFeedMethanol := 1.0, rTopMethanol := 1.0, rBottomMethanol := 1.0, rAlpha := 1.0, rQFactor := 1.0, bValid => bValid_o, rRefluxRatio => rRefluxRatio_o, rRmin => rRmin_o, rRatioToMin => rRatioToMin_o, bOverReflux => bOverReflux_o, bUnderReflux => bUnderReflux_o, rTheoStages => rTheoStages_o);
END_PROGRAM
