PROGRAM TC_FC_DL_McRigidTappingSync
VAR
    rPitch : REAL;
    rRpm : REAL;
    rFeedMmMin : REAL;
    rDepthMm : REAL;
    rAccumPitch : REAL;
    rFeedIdeal_o : REAL;
    rErrPct_o : REAL;
    rPitchDev_o : REAL;
    bSyncOk_o : BOOL;
END_VAR
FC_DL_McRigidTappingSync(rPitch := 1.5, rRpm := 800.0, rFeedMmMin := 1215.0, rDepthMm := 30.0, rAccumPitch := 0.0, rFeedIdeal => rFeedIdeal_o, rErrPct => rErrPct_o, rPitchDev => rPitchDev_o, bSyncOk => bSyncOk_o);
END_PROGRAM
