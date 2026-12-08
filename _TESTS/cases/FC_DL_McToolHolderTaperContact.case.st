PROGRAM TC_FC_DL_McToolHolderTaperContact
VAR
    rClampForceN : REAL;
    rTaperAreaMm2 : REAL;
    rRpm : REAL;
    rBaseMpa : REAL;
    rSpeedRef : REAL;
    rContactMpa_o : REAL;
    rNeedMpa_o : REAL;
    bContactOk_o : BOOL;
END_VAR
FC_DL_McToolHolderTaperContact(rClampForceN := 18000.0, rTaperAreaMm2 := 1500.0, rRpm := 12000.0, rBaseMpa := 12.0, rSpeedRef := 10000.0, rContactMpa => rContactMpa_o, rNeedMpa => rNeedMpa_o, bContactOk => bContactOk_o);
END_PROGRAM
