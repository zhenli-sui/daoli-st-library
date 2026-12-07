PROGRAM TC_FB_DL_PelletMillDieClampSeq
VAR
    u : FB_DL_PelletMillDieClampSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, bZeroSpeed := TRUE, bGateClosed := TRUE, bDoorOpen := TRUE, rClampPress := 1.0, rClampPressSet := 1.0, rLeakDropMax := 1.0, bDieSeated := TRUE, tExchangeTimeout := T#100ms);
END_PROGRAM
