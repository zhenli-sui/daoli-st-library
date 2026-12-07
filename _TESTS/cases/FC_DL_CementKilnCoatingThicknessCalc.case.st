PROGRAM TC_FC_DL_CementKilnCoatingThicknessCalc
VAR
    r : BOOL;
    fCoatThkMm_o : REAL;
    fThermalResist_o : REAL;
    bBrickWorn_o : BOOL;
    bCoatThin_o : BOOL;
    bCoatThick_o : BOOL;
END_VAR
r := FC_DL_CementKilnCoatingThicknessCalc(fRefTempC := 1.0, fShellTempC := 1.0, fBrickThkMm := 1.0, fBrickLambda := 1.0, fCoatLambda := 1.0, fHeatFluxKwM2 := 1.0, fCoatThkMm => fCoatThkMm_o, fThermalResist => fThermalResist_o, bBrickWorn => bBrickWorn_o, bCoatThin => bCoatThin_o, bCoatThick => bCoatThick_o);
END_PROGRAM
