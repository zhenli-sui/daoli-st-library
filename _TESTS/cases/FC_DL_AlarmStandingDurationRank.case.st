PROGRAM TC_FC_DL_AlarmStandingDurationRank
VAR
    r : BOOL;
    nTopIdx_o : INT;
    fTopDurH_o : REAL;
    nOver24h_o : INT;
    nBad_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AlarmStandingDurationRank(nCnt := 1, aDurH := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nTop := 1, nTopIdx => nTopIdx_o, fTopDurH => fTopDurH_o, nOver24h => nOver24h_o, nBad => nBad_o, bOk => bOk_o);
END_PROGRAM
