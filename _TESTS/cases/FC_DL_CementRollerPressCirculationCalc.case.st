PROGRAM TC_FC_DL_CementRollerPressCirculationCalc
VAR
    r : BOOL;
    fCircRatio_o : REAL;
    fThroughputTph_o : REAL;
    fSpecPowerKwhT_o : REAL;
    fYieldPct_o : REAL;
    bUnderPressed_o : BOOL;
    bOverCirc_o : BOOL;
END_VAR
r := FC_DL_CementRollerPressCirculationCalc(fFreshTph := 1.0, fRecircTph := 1.0, fFinesTph := 1.0, fPowerKw := 1.0, fCircRatio => fCircRatio_o, fThroughputTph => fThroughputTph_o, fSpecPowerKwhT => fSpecPowerKwhT_o, fYieldPct => fYieldPct_o, bUnderPressed => bUnderPressed_o, bOverCirc => bOverCirc_o);
END_PROGRAM
