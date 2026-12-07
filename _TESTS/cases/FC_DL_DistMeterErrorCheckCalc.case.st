PROGRAM TC_FC_DL_DistMeterErrorCheckCalc
VAR
    r : REAL;
    rTotalErrPct_o : REAL;
    rAngleTermPct_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_DistMeterErrorCheckCalc(rCtRatioErrPct := 1.0, rCtAngleMin := 1.0, rPtRatioErrPct := 1.0, rPtAngleMin := 1.0, rMeterErrPct := 1.0, rPf := 1.0, rLimitPct := 1.0, rTotalErrPct => rTotalErrPct_o, rAngleTermPct => rAngleTermPct_o, bOk => bOk_o);
END_PROGRAM
