PROGRAM TC_FC_DL_McBatchReadFrameLimits
VAR
    r : BOOL;
    iLimit_o : INT;
    iBytes_o : INT;
    iFrames_o : INT;
    bSplit_o : BOOL;
END_VAR
r := FC_DL_McBatchReadFrameLimits(iSubCmd := 1, iPoints := 1, iLimit => iLimit_o, iBytes => iBytes_o, iFrames => iFrames_o, bSplit => bSplit_o);
END_PROGRAM
