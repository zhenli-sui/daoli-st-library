PROGRAM TC_FC_DL_SteelRhCirculationRateCalc
VAR
    r : BOOL;
    rQc_o : REAL;
    rTurn_o : REAL;
    rTNeed_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelRhCirculationRateCalc(rGasNl := 1.0, rNozzleD := 1.0, rWeightT := 1.0, rTreatMin := 1.0, rTargetTurn := 1.0, rQc => rQc_o, rTurn => rTurn_o, rTNeed => rTNeed_o, iTier => iTier_o);
END_PROGRAM
