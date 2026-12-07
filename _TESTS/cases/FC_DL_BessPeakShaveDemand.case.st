PROGRAM TC_FC_DL_BessPeakShaveDemand
VAR
    r : BOOL;
    fPeakKw_o : REAL;
    fEnergyKwh_o : REAL;
    fDurationH_o : REAL;
    nExceedPts_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_BessPeakShaveDemand(nPts := 1, aLoadKw := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], fTargetKw := 1.0, fDtH := 1.0, fPeakKw => fPeakKw_o, fEnergyKwh => fEnergyKwh_o, fDurationH => fDurationH_o, nExceedPts => nExceedPts_o, bOk => bOk_o);
END_PROGRAM
