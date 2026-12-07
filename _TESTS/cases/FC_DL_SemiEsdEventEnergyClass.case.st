PROGRAM TC_FC_DL_SemiEsdEventEnergyClass
VAR
    r : BOOL;
    fEnergyMj_o : REAL;
    nClass_o : INT;
    bRisk_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiEsdEventEnergyClass(fPeakA := 1.0, fIndUH := 1.0, fEnergyMj => fEnergyMj_o, nClass => nClass_o, bRisk => bRisk_o, bOk => bOk_o);
END_PROGRAM
