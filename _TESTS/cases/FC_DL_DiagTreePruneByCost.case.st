PROGRAM TC_FC_DL_DiagTreePruneByCost
VAR
    r : INT;
    nBest_o : INT;
    rBestRatio_o : REAL;
    nPruneMask_o : INT;
    nPruneCnt_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_DiagTreePruneByCost(aPHit := [1, 1, 1, 1, 1, 1, 1, 1], aCost := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aWeight := [1, 1, 1, 1, 1, 1, 1, 1], nCount := 1, nBest => nBest_o, rBestRatio => rBestRatio_o, nPruneMask => nPruneMask_o, nPruneCnt => nPruneCnt_o, bValid => bValid_o);
END_PROGRAM
