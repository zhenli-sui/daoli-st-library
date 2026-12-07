PROGRAM TC_FC_DL_SteelCcmSecWaterRatioCalc
VAR
    r : BOOL;
    rRatio_o : REAL;
    rMassFlow_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelCcmSecWaterRatioCalc(rWaterLpm := 1.0, rSpeedMpm := 1.0, rThickMm := 1.0, rWidthMm := 1.0, iSection := 1, rRatio => rRatio_o, rMassFlow => rMassFlow_o, iTier => iTier_o);
END_PROGRAM
