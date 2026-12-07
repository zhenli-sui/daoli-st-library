PROGRAM TC_FC_DL_FaultSnapshotIntegrityCheck
VAR
    r : INT;
    nValidCh_o : INT;
    rCompletenessPct_o : REAL;
    nIssueMask_o : INT;
    nTrustLevel_o : INT;
END_VAR
r := FC_DL_FaultSnapshotIntegrityCheck(aValue := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nExpect := 1, rLo := 1.0, rHi := 1.0, dwTsPrev := 16#01, dwTsNow := 16#01, nValidCh => nValidCh_o, rCompletenessPct => rCompletenessPct_o, nIssueMask => nIssueMask_o, nTrustLevel => nTrustLevel_o);
END_PROGRAM
