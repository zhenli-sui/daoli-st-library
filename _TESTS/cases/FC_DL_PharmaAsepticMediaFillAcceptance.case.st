PROGRAM TC_FC_DL_PharmaAsepticMediaFillAcceptance
VAR
    r : BOOL;
    rPointPct_o : REAL;
    rUpperPct_o : REAL;
    bAccept_o : BOOL;
    bZeroGrowth_o : BOOL;
    bSampleWarn_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_PharmaAsepticMediaFillAcceptance(nFilled := 1, nContaminated := 1, rZ := 1.0, rMaxRatePct := 1.0, rPointPct => rPointPct_o, rUpperPct => rUpperPct_o, bAccept => bAccept_o, bZeroGrowth => bZeroGrowth_o, bSampleWarn => bSampleWarn_o, bBad => bBad_o);
END_PROGRAM
