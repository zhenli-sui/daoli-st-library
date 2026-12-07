PROGRAM TC_FC_DL_AlarmAckLatencyPercentile
VAR
    r : BOOL;
    fP50_o : REAL;
    fP90_o : REAL;
    nOverTgt_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AlarmAckLatencyPercentile(nCnt := 1, aAckMin := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], fTarget := 1.0, fP50 => fP50_o, fP90 => fP90_o, nOverTgt => nOverTgt_o, bOk => bOk_o);
END_PROGRAM
