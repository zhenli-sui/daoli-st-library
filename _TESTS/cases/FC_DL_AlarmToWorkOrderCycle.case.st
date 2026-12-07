PROGRAM TC_FC_DL_AlarmToWorkOrderCycle
VAR
    r : BOOL;
    fAvgH_o : REAL;
    nStillOpen_o : INT;
    nOverTgt_o : INT;
    bNoClose_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_AlarmToWorkOrderCycle(nCnt := 1, aOpenH := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aCloseH := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], fTargetH := 1.0, fAvgH => fAvgH_o, nStillOpen => nStillOpen_o, nOverTgt => nOverTgt_o, bNoClose => bNoClose_o, bOk => bOk_o);
END_PROGRAM
