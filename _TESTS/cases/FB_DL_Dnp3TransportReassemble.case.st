PROGRAM TC_FB_DL_Dnp3TransportReassemble
VAR
    u : FB_DL_Dnp3TransportReassemble;
END_VAR
u(bNewSeg := TRUE, nSeq := 1, bFir := TRUE, bFin := TRUE, aSeg := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nSegLen := 1, rNowMs := 1.0, rTimeoutMs := 1.0, bReset := TRUE);
END_PROGRAM
