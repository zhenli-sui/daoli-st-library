PROGRAM TC_FB_DL_DistBusAutoTransferSeq
VAR
    u : FB_DL_DistBusAutoTransferSeq;
END_VAR
u(bEnable := TRUE, bInhibit := TRUE, bWorkVoltOk := TRUE, bStandbyVoltOk := TRUE, bWorkClosed := TRUE, bTieClosed := TRUE, tDelay := T#100ms, tGap := T#100ms, tVerify := T#100ms, bReset := TRUE);
END_PROGRAM
