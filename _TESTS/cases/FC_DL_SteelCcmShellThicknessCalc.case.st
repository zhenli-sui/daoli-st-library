PROGRAM TC_FC_DL_SteelCcmShellThicknessCalc
VAR
    r : BOOL;
    rShellMm_o : REAL;
    rTimeMin_o : REAL;
    rVmax_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelCcmShellThicknessCalc(rMoldLenM := 1.0, rSpeedMpm := 1.0, rKshell := 1.0, rDminMm := 1.0, rShellMm => rShellMm_o, rTimeMin => rTimeMin_o, rVmax => rVmax_o, iTier => iTier_o);
END_PROGRAM
