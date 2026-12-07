PROGRAM TC_FC_DL_OcppJsonHeartbeatDue
VAR
    r : BOOL;
    rNextS_o : REAL;
    rElapsedS_o : REAL;
END_VAR
r := FC_DL_OcppJsonHeartbeatDue(rNowS := 1.0, rLastBeatS := 1.0, nIntervalS := 1, nJitterPct := 1, rNextS => rNextS_o, rElapsedS => rElapsedS_o);
END_PROGRAM
