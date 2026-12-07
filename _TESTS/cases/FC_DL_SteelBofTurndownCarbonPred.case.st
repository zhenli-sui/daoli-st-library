PROGRAM TC_FC_DL_SteelBofTurndownCarbonPred
VAR
    r : BOOL;
    rCEnd_o : REAL;
    rGap_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelBofTurndownCarbonPred(rCMeas := 1.0, rTRemain := 1.0, rIntensity := 1.0, rCTarget := 1.0, rCEnd => rCEnd_o, rGap => rGap_o, iTier => iTier_o);
END_PROGRAM
