PROGRAM TC_FC_DL_DistDgSyncCheckCalc
VAR
    r : BOOL;
    rVDiffPct_o : REAL;
    rFDiffHz_o : REAL;
    rPhDiffDeg_o : REAL;
    bSyncOk_o : BOOL;
    nBlockReason_o : INT;
END_VAR
r := FC_DL_DistDgSyncCheckCalc(rGridV := 1.0, rGridHz := 1.0, rGridPhaseDeg := 1.0, rDgV := 1.0, rDgHz := 1.0, rDgPhaseDeg := 1.0, rULimPct := 1.0, rFLimHz := 1.0, rPhLimDeg := 1.0, rVDiffPct => rVDiffPct_o, rFDiffHz => rFDiffHz_o, rPhDiffDeg => rPhDiffDeg_o, bSyncOk => bSyncOk_o, nBlockReason => nBlockReason_o);
END_PROGRAM
