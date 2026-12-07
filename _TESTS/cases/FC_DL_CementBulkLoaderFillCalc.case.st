PROGRAM TC_FC_DL_CementBulkLoaderFillCalc
VAR
    r : BOOL;
    fFillPct_o : REAL;
    fRemainMin_o : REAL;
    fTrucksAvail_o : REAL;
    bOverload_o : BOOL;
    bCanFinish_o : BOOL;
END_VAR
r := FC_DL_CementBulkLoaderFillCalc(fTruckCapT := 1.0, fLoadedT := 1.0, fLoadRateTph := 1.0, fSiloLevelPct := 1.0, fSiloCapT := 1.0, fFillPct => fFillPct_o, fRemainMin => fRemainMin_o, fTrucksAvail => fTrucksAvail_o, bOverload => bOverload_o, bCanFinish => bCanFinish_o);
END_PROGRAM
