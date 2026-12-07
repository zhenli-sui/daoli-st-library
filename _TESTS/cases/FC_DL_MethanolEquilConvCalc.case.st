PROGRAM TC_FC_DL_MethanolEquilConvCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rConvCo_o : REAL;
    rConvCo2_o : REAL;
    rEquilMethanolPct_o : REAL;
    rH2CoRatio_o : REAL;
    bRatioLow_o : BOOL;
END_VAR
r := FC_DL_MethanolEquilConvCalc(rTemp := 1.0, rPress := 1.0, rH2Pct := 1.0, rCoPct := 1.0, rCo2Pct := 1.0, rInertPct := 1.0, rKpCo := 1.0, rKpCo2 := 1.0, bValid => bValid_o, rConvCo => rConvCo_o, rConvCo2 => rConvCo2_o, rEquilMethanolPct => rEquilMethanolPct_o, rH2CoRatio => rH2CoRatio_o, bRatioLow => bRatioLow_o);
END_PROGRAM
