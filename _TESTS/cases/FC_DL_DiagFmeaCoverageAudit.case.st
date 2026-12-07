PROGRAM TC_FC_DL_DiagFmeaCoverageAudit
VAR
    r : REAL;
    rCoveragePct_o : REAL;
    nHighCount_o : INT;
    nGapIdx_o : INT;
    nGapCount_o : INT;
    nVerdict_o : INT;
END_VAR
r := FC_DL_DiagFmeaCoverageAudit(aRpn := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aCovered := [TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE], rHighRpn := 1.0, rCoveragePct => rCoveragePct_o, nHighCount => nHighCount_o, nGapIdx => nGapIdx_o, nGapCount => nGapCount_o, nVerdict => nVerdict_o);
END_PROGRAM
