PROGRAM TC_FC_DL_BessUsableEnergyWindow
VAR
    r : BOOL;
    fUsableKwh_o : REAL;
    fRoomKwh_o : REAL;
    fDurationH_o : REAL;
    bOutOfWindow_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_BessUsableEnergyWindow(fCapKwh := 1.0, fSocPct := 1.0, fSocLoPct := 1.0, fSocHiPct := 1.0, fSohPct := 1.0, fPcsKw := 1.0, fDisEffPct := 1.0, fChEffPct := 1.0, fUsableKwh => fUsableKwh_o, fRoomKwh => fRoomKwh_o, fDurationH => fDurationH_o, bOutOfWindow => bOutOfWindow_o, bOk => bOk_o);
END_PROGRAM
