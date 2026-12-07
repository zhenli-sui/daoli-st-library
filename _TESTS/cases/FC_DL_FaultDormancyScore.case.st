PROGRAM TC_FC_DL_FaultDormancyScore
VAR
    r : REAL;
    nLevel_o : INT;
    bEscalate_o : BOOL;
END_VAR
r := FC_DL_FaultDormancyScore(nOccur := 1, rWindowH := 1.0, rDutyPct := 1.0, rMedianGapH := 1.0, rSinceLastH := 1.0, nLevel => nLevel_o, bEscalate => bEscalate_o);
END_PROGRAM
