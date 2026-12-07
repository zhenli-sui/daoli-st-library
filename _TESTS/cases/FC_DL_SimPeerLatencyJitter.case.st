PROGRAM TC_FC_DL_SimPeerLatencyJitter
VAR
    r : BOOL;
    rLatencyMs_o : REAL;
    bTimeout_o : BOOL;
    rMarginMs_o : REAL;
    rUtilPct_o : REAL;
END_VAR
r := FC_DL_SimPeerLatencyJitter(rClockS := 1.0, rBaseMs := 1.0, rAmpMs := 1.0, rFreqHz := 1.0, rTimeoutMs := 1.0, rLatencyMs => rLatencyMs_o, bTimeout => bTimeout_o, rMarginMs => rMarginMs_o, rUtilPct => rUtilPct_o);
END_PROGRAM
