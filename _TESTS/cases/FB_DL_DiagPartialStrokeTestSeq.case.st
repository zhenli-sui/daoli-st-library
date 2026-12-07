PROGRAM TC_FB_DL_DiagPartialStrokeTestSeq
VAR
    u : FB_DL_DiagPartialStrokeTestSeq;
END_VAR
u(bStart := TRUE, bAbort := TRUE, rPosFb := 1.0, rPosClosed := 1.0, rCmdTarget := 1.0, rPosTol := 1.0, rMinTravel := 1.0, tTravel := T#100ms, tHold := T#100ms, tReturn := T#100ms);
END_PROGRAM
