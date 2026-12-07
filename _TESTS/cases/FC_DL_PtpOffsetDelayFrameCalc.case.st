PROGRAM TC_FC_DL_PtpOffsetDelayFrameCalc
VAR
    r : BOOL;
    rOffsetMs_o : REAL;
    rDelayMs_o : REAL;
    bSyncOk_o : BOOL;
    rRoundTripMs_o : REAL;
END_VAR
r := FC_DL_PtpOffsetDelayFrameCalc(rT1Ms := 1.0, rT2Ms := 1.0, rT3Ms := 1.0, rT4Ms := 1.0, rOffLimMs := 1.0, rOffsetMs => rOffsetMs_o, rDelayMs => rDelayMs_o, bSyncOk => bSyncOk_o, rRoundTripMs => rRoundTripMs_o);
END_PROGRAM
