PROGRAM TC_FC_DL_SemiBoardTestRetestDelta
VAR
    r : BOOL;
    fFpyPct_o : REAL;
    fRtyPct_o : REAL;
    fDeltaPct_o : REAL;
    nRescued_o : INT;
    bDataBad_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiBoardTestRetestDelta(nTotal := 1, nFirstPass := 1, nFinalPass := 1, fFpyPct => fFpyPct_o, fRtyPct => fRtyPct_o, fDeltaPct => fDeltaPct_o, nRescued => nRescued_o, bDataBad => bDataBad_o, bOk => bOk_o);
END_PROGRAM
