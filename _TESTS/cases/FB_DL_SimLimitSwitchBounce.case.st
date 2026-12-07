PROGRAM TC_FB_DL_SimLimitSwitchBounce
VAR
    u : FB_DL_SimLimitSwitchBounce;
END_VAR
u(bEnable := TRUE, bPhys := TRUE, fBounceMs := 1.0, nToggles := 1, fDtMs := 1.0);
END_PROGRAM
