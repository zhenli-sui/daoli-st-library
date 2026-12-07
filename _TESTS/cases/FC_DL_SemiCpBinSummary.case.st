PROGRAM TC_FC_DL_SemiCpBinSummary
VAR
    r : BOOL;
    nTotal_o : INT;
    fYieldPct_o : REAL;
    nTopBadIdx_o : INT;
    fTopBadPct_o : REAL;
    bLowYield_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SemiCpBinSummary(nBins := 1, aCnt := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nGoodBin := 1, nTotal => nTotal_o, fYieldPct => fYieldPct_o, nTopBadIdx => nTopBadIdx_o, fTopBadPct => fTopBadPct_o, bLowYield => bLowYield_o, bOk => bOk_o);
END_PROGRAM
