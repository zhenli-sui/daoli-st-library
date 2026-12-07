PROGRAM TC_FC_DL_GrindClassifyCirculatingLoad
VAR
    r : BOOL;
    fCircLoad_o : REAL;
    fSandTph_o : REAL;
    fTotalTph_o : REAL;
    bAbnormal_o : BOOL;
END_VAR
r := FC_DL_GrindClassifyCirculatingLoad(fFeedGradePct := 1.0, fOverflowPct := 1.0, fSandPct := 1.0, fFreshTph := 1.0, fCircLoad => fCircLoad_o, fSandTph => fSandTph_o, fTotalTph => fTotalTph_o, bAbnormal => bAbnormal_o);
END_PROGRAM
