PROGRAM TC_FC_DL_AlarmPriorityRebalance
VAR
    r : INT;
    nSuggest_o : INT;
    nAction_o : INT;
    bP1Quota_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_AlarmPriorityRebalance(nEffect := 1, nRespSec := 1, nPriority := 1, nSuggest => nSuggest_o, nAction => nAction_o, bP1Quota => bP1Quota_o, bValid => bValid_o);
END_PROGRAM
