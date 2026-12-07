PROGRAM TC_FC_DL_CementMillBallGradingCalc
VAR
    r : BOOL;
    fVolumeM3_o : REAL;
    fFillRatio_o : REAL;
    fSpecPowerKwhT_o : REAL;
    bFillLow_o : BOOL;
    bFillHigh_o : BOOL;
END_VAR
r := FC_DL_CementMillBallGradingCalc(fMillDiaM := 1.0, fMillLenM := 1.0, fBallLoadT := 1.0, fBallBulkT := 1.0, fMotorKw := 1.0, fOutputTph := 1.0, fVolumeM3 => fVolumeM3_o, fFillRatio => fFillRatio_o, fSpecPowerKwhT => fSpecPowerKwhT_o, bFillLow => bFillLow_o, bFillHigh => bFillHigh_o);
END_PROGRAM
