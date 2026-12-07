PROGRAM TC_FC_DL_PlasGateShearRateCalc
VAR
    r : BOOL;
    rQmax_o : REAL;
    rVelMax_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_PlasGateShearRateCalc(rGateW := 1.0, rGateH := 1.0, rShearMax := 1.0, rScrewD := 1.0, rQmax => rQmax_o, rVelMax => rVelMax_o, iTier => iTier_o);
END_PROGRAM
