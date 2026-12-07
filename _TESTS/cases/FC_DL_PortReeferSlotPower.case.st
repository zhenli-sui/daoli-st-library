PROGRAM TC_FC_DL_PortReeferSlotPower
VAR
    r : REAL;
    rMarginPct_o : REAL;
    nAddable_o : INT;
    bShortage_o : BOOL;
END_VAR
r := FC_DL_PortReeferSlotPower(nSlot40 := 1, nSlot20 := 1, rKw40 := 1.0, rKw20 := 1.0, rCoincidence := 1.0, rTxKva := 1.0, rPf := 1.0, rReservePct := 1.0, rMarginPct => rMarginPct_o, nAddable => nAddable_o, bShortage => bShortage_o);
END_PROGRAM
