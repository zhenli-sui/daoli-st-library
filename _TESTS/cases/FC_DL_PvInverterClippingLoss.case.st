PROGRAM TC_FC_DL_PvInverterClippingLoss
VAR
    r : BOOL;
    fEtotalKwh_o : REAL;
    fEclipKwh_o : REAL;
    fLossPct_o : REAL;
    fDcAcRatio_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PvInverterClippingLoss(nPts := 1, aPdc := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], fPacLim := 1.0, fDtH := 1.0, fEtotalKwh => fEtotalKwh_o, fEclipKwh => fEclipKwh_o, fLossPct => fLossPct_o, fDcAcRatio => fDcAcRatio_o, bOk => bOk_o);
END_PROGRAM
