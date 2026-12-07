PROGRAM TC_FB_DL_PortSpreaderTwistLockSeq
VAR
    u : FB_DL_PortSpreaderTwistLockSeq;
END_VAR
u(bLockFL := TRUE, bLockFR := TRUE, bLockRL := TRUE, bLockRR := TRUE, bOpenFL := TRUE, bOpenFR := TRUE, bOpenRL := TRUE, bOpenRR := TRUE, bCmdLift := TRUE, bCmdRelease := TRUE, bReset := TRUE, rTimeoutS := 1.0, rDtS := 1.0);
END_PROGRAM
