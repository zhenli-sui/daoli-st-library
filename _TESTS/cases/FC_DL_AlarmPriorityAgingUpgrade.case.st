PROGRAM TC_FC_DL_AlarmPriorityAgingUpgrade
VAR
    r : BOOL;
    nPriOut_o : INT;
    bUpgraded_o : BOOL;
    bStarved_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AlarmPriorityAgingUpgrade(nPri := 1, fPendingH := 1.0, nPriOut => nPriOut_o, bUpgraded => bUpgraded_o, bStarved => bStarved_o, bOk => bOk_o);
END_PROGRAM
