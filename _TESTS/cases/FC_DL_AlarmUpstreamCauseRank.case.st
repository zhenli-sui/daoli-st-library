PROGRAM TC_FC_DL_AlarmUpstreamCauseRank
VAR
    r : INT;
    nTop_o : INT;
    rTopScore_o : REAL;
    nSecond_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_AlarmUpstreamCauseRank(aHop := [1, 1, 1, 1, 1, 1, 1, 1], aFanout := [1, 1, 1, 1, 1, 1, 1, 1], aFirst := [TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE], nCount := 1, nTop => nTop_o, rTopScore => rTopScore_o, nSecond => nSecond_o, bValid => bValid_o);
END_PROGRAM
