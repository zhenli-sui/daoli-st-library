PROGRAM TC_FC_DL_AsrsSlotLoadCapacityMatch
VAR
    rLayerCapKg : REAL;
    rLayerUsedKg : REAL;
    rLoadKg : REAL;
    nLayerNo : INT;
    rHeightDerate : REAL;
    rRemainKg_o : REAL;
    rUsePct_o : REAL;
    bAllowed_o : BOOL;
END_VAR
FC_DL_AsrsSlotLoadCapacityMatch(rLayerCapKg := 3000.0, rLayerUsedKg := 1800.0, rLoadKg := 900.0, nLayerNo := 7, rHeightDerate := 0.7, rRemainKg => rRemainKg_o, rUsePct => rUsePct_o, bAllowed => bAllowed_o);
END_PROGRAM
