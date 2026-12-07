PROGRAM TC_FC_DL_ModbusExceptionActionMap
VAR
    r : BOOL;
    nAction_o : INT;
    bRetryable_o : BOOL;
    nBackoffMs_o : INT;
    bAlarm_o : BOOL;
    nSeverity_o : INT;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_ModbusExceptionActionMap(nCode := 1, nAction => nAction_o, bRetryable => bRetryable_o, nBackoffMs => nBackoffMs_o, bAlarm => bAlarm_o, nSeverity => nSeverity_o, bKnown => bKnown_o);
END_PROGRAM
