PROGRAM TC_FC_DL_MaintProofTestCoverageGapCalc
VAR
    r : INT;
    nOverdue_o : INT;
    rMaxRatio_o : REAL;
    nWorstIdx_o : INT;
    nAction_o : INT;
    bAnyOverdue_o : BOOL;
END_VAR
r := FC_DL_MaintProofTestCoverageGapCalc(aDaysSince := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aIntervalDays := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nOverdue => nOverdue_o, rMaxRatio => rMaxRatio_o, nWorstIdx => nWorstIdx_o, nAction => nAction_o, bAnyOverdue => bAnyOverdue_o);
END_PROGRAM
