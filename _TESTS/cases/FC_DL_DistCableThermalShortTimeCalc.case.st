PROGRAM TC_FC_DL_DistCableThermalShortTimeCalc
VAR
    r : BOOL;
    rSminMm2_o : REAL;
    rTmaxS_o : REAL;
    bThermalOk_o : BOOL;
    rMarginPct_o : REAL;
END_VAR
r := FC_DL_DistCableThermalShortTimeCalc(rIscA := 1.0, rClearS := 1.0, rSectionMm2 := 1.0, rKCoeff := 1.0, rSminMm2 => rSminMm2_o, rTmaxS => rTmaxS_o, bThermalOk => bThermalOk_o, rMarginPct => rMarginPct_o);
END_PROGRAM
