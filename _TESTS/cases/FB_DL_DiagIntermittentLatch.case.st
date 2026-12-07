PROGRAM TC_FB_DL_DiagIntermittentLatch
VAR
    u : FB_DL_DiagIntermittentLatch;
END_VAR
u(bEn := TRUE, bSignal := TRUE, nNeed := 1, tWindow := T#100ms, bAck := TRUE);
END_PROGRAM
