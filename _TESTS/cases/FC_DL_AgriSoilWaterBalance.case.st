PROGRAM TC_FC_DL_AgriSoilWaterBalance
VAR
    r : BOOL;
    fStorage_o : REAL;
    fAwPct_o : REAL;
    bNeedIrrig_o : BOOL;
    bSaturated_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AgriSoilWaterBalance(fStoragePrev := 1.0, fRainMm := 1.0, fIrrMm := 1.0, fEtcMm := 1.0, fDrainMm := 1.0, fFcMm := 1.0, fWpMm := 1.0, fStorage => fStorage_o, fAwPct => fAwPct_o, bNeedIrrig => bNeedIrrig_o, bSaturated => bSaturated_o, bOk => bOk_o);
END_PROGRAM
