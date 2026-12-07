PROGRAM TC_FB_DL_SimSensorStuckAt
VAR
    u : FB_DL_SimSensorStuckAt;
END_VAR
u(bEnable := TRUE, fIn := 1.0, bInject := TRUE, nHoldMs := 1.0, fRecoverRate := 1.0, fDtMs := 1.0);
END_PROGRAM
