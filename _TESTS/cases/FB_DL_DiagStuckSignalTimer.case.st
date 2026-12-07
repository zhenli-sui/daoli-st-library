PROGRAM TC_FB_DL_DiagStuckSignalTimer
VAR
    u : FB_DL_DiagStuckSignalTimer;
END_VAR
u(rMeasure := 1.0, rRef := 1.0, rStuckBand := 1.0, rRefDeltaBand := 1.0, tConfirm := T#100ms, bReset := TRUE);
END_PROGRAM
