PROGRAM TC_FC_DL_SteelCcmMoldHeatFluxCalc
VAR
    r : BOOL;
    rQkwm2_o : REAL;
    rQmw_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelCcmMoldHeatFluxCalc(rFlowLpm := 1.0, rDeltaT := 1.0, rPerimM := 1.0, rLenM := 1.0, rQkwm2 => rQkwm2_o, rQmw => rQmw_o, iTier => iTier_o);
END_PROGRAM
