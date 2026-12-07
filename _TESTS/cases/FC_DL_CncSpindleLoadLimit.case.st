PROGRAM TC_FC_DL_CncSpindleLoadLimit
VAR
    r : BOOL;
    fPlimKw_o : REAL;
    fOverridePct_o : REAL;
    bTorqueLimited_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_CncSpindleLoadLimit(fPratedKw := 1.0, fTratedNm := 1.0, fRpm := 1.0, fPcKw := 1.0, fPlimKw => fPlimKw_o, fOverridePct => fOverridePct_o, bTorqueLimited => bTorqueLimited_o, bOk => bOk_o);
END_PROGRAM
