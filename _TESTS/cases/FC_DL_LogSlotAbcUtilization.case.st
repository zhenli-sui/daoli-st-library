PROGRAM TC_FC_DL_LogSlotAbcUtilization
VAR
    r : BOOL;
    fUtilPct_o : REAL;
    fUtilAPct_o : REAL;
    bHotFull_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_LogSlotAbcUtilization(nSlots := 1, nUsed := 1, nSlotA := 1, nUsedA := 1, fUtilPct => fUtilPct_o, fUtilAPct => fUtilAPct_o, bHotFull => bHotFull_o, bOk => bOk_o);
END_PROGRAM
