PROGRAM TC_FC_DL_LogMergeGapSpacing
VAR
    r : BOOL;
    fReqGapM_o : REAL;
    fSlackM_o : REAL;
    bOk2_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_LogMergeGapSpacing(fSpeed1 := 1.0, fSpeed2 := 1.0, fRespS := 1.0, fMarginM := 1.0, fActualGapM := 1.0, fReqGapM => fReqGapM_o, fSlackM => fSlackM_o, bOk2 => bOk2_o, bOk => bOk_o);
END_PROGRAM
