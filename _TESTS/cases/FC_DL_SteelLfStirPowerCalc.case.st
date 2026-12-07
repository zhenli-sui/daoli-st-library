PROGRAM TC_FC_DL_SteelLfStirPowerCalc
VAR
    r : BOOL;
    rEpsW_o : REAL;
    rQReq_o : REAL;
    rEpsKW_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelLfStirPowerCalc(rWeightT := 1.0, rGasNl := 1.0, rTempK := 1.0, rDepthM := 1.0, rEpsTarget := 1.0, rEpsW => rEpsW_o, rQReq => rQReq_o, rEpsKW => rEpsKW_o, iTier => iTier_o);
END_PROGRAM
