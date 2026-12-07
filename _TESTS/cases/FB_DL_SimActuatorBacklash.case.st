PROGRAM TC_FB_DL_SimActuatorBacklash
VAR
    u : FB_DL_SimActuatorBacklash;
END_VAR
u(bEnable := TRUE, fCmd := 1.0, fBacklash := 1.0, fDeadband := 1.0, fRatePctS := 1.0, fDtMs := 1.0);
END_PROGRAM
