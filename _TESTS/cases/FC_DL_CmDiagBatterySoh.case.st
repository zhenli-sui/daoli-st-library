PROGRAM TC_FC_DL_CmDiagBatterySoh
VAR
    r : BOOL;
    rSohC_o : REAL;
    rSohR_o : REAL;
    rSoh_o : REAL;
    iTier_o : INT;
END_VAR
r := FC_DL_CmDiagBatterySoh(rC0Ah := 1.0, rCAh := 1.0, rR0Mohm := 1.0, rRMohm := 1.0, rSohC => rSohC_o, rSohR => rSohR_o, rSoh => rSoh_o, iTier => iTier_o);
END_PROGRAM
