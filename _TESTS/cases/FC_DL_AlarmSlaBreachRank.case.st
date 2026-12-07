PROGRAM TC_FC_DL_AlarmSlaBreachRank
VAR
    r : BOOL;
    fBreachRatio_o : REAL;
    fRankScore_o : REAL;
    bBreached_o : BOOL;
    bEscalate_o : BOOL;
END_VAR
r := FC_DL_AlarmSlaBreachRank(fAckDelayS := 1.0, fSlaS := 1.0, iPriority := 1, nRepeat := 1, fBreachRatio => fBreachRatio_o, fRankScore => fRankScore_o, bBreached => bBreached_o, bEscalate => bEscalate_o);
END_PROGRAM
