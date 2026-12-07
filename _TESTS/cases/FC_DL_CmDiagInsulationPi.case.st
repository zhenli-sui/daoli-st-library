PROGRAM TC_FC_DL_CmDiagInsulationPi
VAR
    r : BOOL;
    rPi_o : REAL;
    rDar_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagInsulationPi(rR1min := 1.0, rR10min := 1.0, rR60s := 1.0, rR15s := 1.0, rPi => rPi_o, rDar => rDar_o, iTier => iTier_o);
END_PROGRAM
