PROGRAM TC_FC_DL_AgriColdStoreLoad
VAR
    r : BOOL;
    fQ1W_o : REAL;
    fQ2W_o : REAL;
    fQ3W_o : REAL;
    fQ4W_o : REAL;
    fTotalKw_o : REAL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriColdStoreLoad(fUaWperK := 1.0, fAreaM2 := 1.0, fTambC := 1.0, fTroomC := 1.0, fProductKg := 1.0, fCpKjKgK := 1.0, fEntryC := 1.0, fCoolHours := 1.0, fRespWperT := 1.0, fVolM3 := 1.0, fAirChangePerDay := 1.0, fQ1W => fQ1W_o, fQ2W => fQ2W_o, fQ3W => fQ3W_o, fQ4W => fQ4W_o, fTotalKw => fTotalKw_o, bOk => bOk_o);
END_PROGRAM
