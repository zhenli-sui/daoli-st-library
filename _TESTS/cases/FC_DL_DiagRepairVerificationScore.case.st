PROGRAM TC_FC_DL_DiagRepairVerificationScore
VAR
    r : INT;
    rScore_o : REAL;
    nVerdict_o : INT;
    bCanClose_o : BOOL;
END_VAR
r := FC_DL_DiagRepairVerificationScore(tSinceRepairH := 1.0, tVerifyWindowH := 1.0, rParamReturnPct := 1.0, nRecurrences := 1, rScore => rScore_o, nVerdict => nVerdict_o, bCanClose => bCanClose_o);
END_PROGRAM
