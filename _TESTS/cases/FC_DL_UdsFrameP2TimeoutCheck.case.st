PROGRAM TC_FC_DL_UdsFrameP2TimeoutCheck
VAR
    r : BOOL;
    bTimeout_o : BOOL;
    iPhase_o : INT;
    fRemainMs_o : REAL;
END_VAR
r := FC_DL_UdsFrameP2TimeoutCheck(fElapsedMs := 1.0, fP2Ms := 1.0, fP2StarMs := 1.0, bPendingSeen := TRUE, fSincePendingMs := 1.0, bTimeout => bTimeout_o, iPhase => iPhase_o, fRemainMs => fRemainMs_o);
END_PROGRAM
