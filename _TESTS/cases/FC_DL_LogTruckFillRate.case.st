PROGRAM TC_FC_DL_LogTruckFillRate
VAR
    r : BOOL;
    fWeightPct_o : REAL;
    fVolPct_o : REAL;
    fFillPct_o : REAL;
    bFull_o : BOOL;
    bOverload_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_LogTruckFillRate(fWeightCapT := 1.0, fWeightActT := 1.0, fVolCapM3 := 1.0, fVolActM3 := 1.0, fWeightPct => fWeightPct_o, fVolPct => fVolPct_o, fFillPct => fFillPct_o, bFull => bFull_o, bOverload => bOverload_o, bOk => bOk_o);
END_PROGRAM
