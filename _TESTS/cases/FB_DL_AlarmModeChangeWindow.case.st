PROGRAM TC_FB_DL_AlarmModeChangeWindow
VAR
    u : FB_DL_AlarmModeChangeWindow;
END_VAR
u(bModeChange := TRUE, bInhibit := TRUE, nHoldCyc := 1, fCycleMs := 1.0, bForce := TRUE);
END_PROGRAM
