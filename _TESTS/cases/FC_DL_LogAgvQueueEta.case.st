PROGRAM TC_FC_DL_LogAgvQueueEta
VAR
    r : BOOL;
    fEtaMin_o : REAL;
    bLate_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_LogAgvQueueEta(nTasks := 1, fCycleMin := 1.0, nFleet := 1, fAvailPct := 1.0, fEtaMin => fEtaMin_o, bLate => bLate_o, bOk => bOk_o);
END_PROGRAM
