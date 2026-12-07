PROGRAM TC_FC_DL_CncCuttingPower
VAR
    r : BOOL;
    fPcKw_o : REAL;
    fTorqueNm_o : REAL;
    fLoadPct_o : REAL;
    bNearLimit_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_CncCuttingPower(fKc := 1.0, fMrr := 1.0, fRpm := 1.0, fPmotorKw := 1.0, fPcKw => fPcKw_o, fTorqueNm => fTorqueNm_o, fLoadPct => fLoadPct_o, bNearLimit => bNearLimit_o, bOk => bOk_o);
END_PROGRAM
