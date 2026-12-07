PROGRAM TC_FC_DL_SteelBofOxygenIntensityCalc
VAR
    r : BOOL;
    rIntensity_o : REAL;
    rPerTon_o : REAL;
    rPredTime_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_SteelBofOxygenIntensityCalc(rTonnage := 1.0, rO2Total := 1.0, rLanceRate := 1.0, rIntensity => rIntensity_o, rPerTon => rPerTon_o, rPredTime => rPredTime_o, iTier => iTier_o);
END_PROGRAM
