PROGRAM TC_FC_DL_NtpTimestampFrameEncode
VAR
    r : BOOL;
    nNtpDays_o : DINT;
    rNtpSecOfDay_o : REAL;
    nFracRaw_o : DINT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_NtpTimestampFrameEncode(nDays1970 := 1, rSecOfDay := 1.0, rFrac := 1.0, nNtpDays => nNtpDays_o, rNtpSecOfDay => rNtpSecOfDay_o, nFracRaw => nFracRaw_o, bValid => bValid_o);
END_PROGRAM
