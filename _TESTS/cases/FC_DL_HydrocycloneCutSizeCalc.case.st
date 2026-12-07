PROGRAM TC_FC_DL_HydrocycloneCutSizeCalc
VAR
    r : BOOL;
    fD50Um_o : REAL;
    fDevPct_o : REAL;
    bTooCoarse_o : BOOL;
    bTooFine_o : BOOL;
END_VAR
r := FC_DL_HydrocycloneCutSizeCalc(fCycloneDiaMm := 1.0, fFeedFlowM3h := 1.0, fKcFactor := 1.0, fTargetD50Um := 1.0, fD50Um => fD50Um_o, fDevPct => fDevPct_o, bTooCoarse => bTooCoarse_o, bTooFine => bTooFine_o);
END_PROGRAM
