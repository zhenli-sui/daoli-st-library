PROGRAM TC_FC_DL_SteelPicklingAcidDemandCalc
VAR
    r : BOOL;
    rFeRate_o : REAL;
    rHclRate_o : REAL;
    rCommLph_o : REAL;
    rFe2Gpl_o : REAL;
    rHourLeft_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelPicklingAcidDemandCalc(rWidthMm := 1.0, rSpeedMpm := 1.0, rScaleGsm := 1.0, rFeFrac := 1.0, rAcidPct := 1.0, rTankM3 := 1.0, rFe2Now := 1.0, rFeRate => rFeRate_o, rHclRate => rHclRate_o, rCommLph => rCommLph_o, rFe2Gpl => rFe2Gpl_o, rHourLeft => rHourLeft_o, iTier => iTier_o);
END_PROGRAM
