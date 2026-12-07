PROGRAM TC_FC_DL_AlarmConsequenceReviewDue
VAR
    r : BOOL;
    nDue_o : INT;
    fWorstOver_o : REAL;
    nWorstIdx_o : INT;
    bAnyDue_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AlarmConsequenceReviewDue(nCnt := 1, aClass := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], aDaysSince := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nDue => nDue_o, fWorstOver => fWorstOver_o, nWorstIdx => nWorstIdx_o, bAnyDue => bAnyDue_o, bOk => bOk_o);
END_PROGRAM
