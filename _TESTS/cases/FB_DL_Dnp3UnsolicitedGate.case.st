PROGRAM TC_FB_DL_Dnp3UnsolicitedGate
VAR
    u : FB_DL_Dnp3UnsolicitedGate;
END_VAR
u(bUnsReady := TRUE, bSentDone := TRUE, rNowMs := 1.0, rQuietMs := 1.0, nMaxBurst := 1, rBackoffMs := 1.0, bEnable := TRUE, bReset := TRUE);
END_PROGRAM
