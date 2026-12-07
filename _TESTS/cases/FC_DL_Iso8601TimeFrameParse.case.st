PROGRAM TC_FC_DL_Iso8601TimeFrameParse
VAR
    r : BOOL;
    nHour_o : INT;
    nMinute_o : INT;
    nSecond_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_Iso8601TimeFrameParse(rBuf := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nHour => nHour_o, nMinute => nMinute_o, nSecond => nSecond_o, bValid => bValid_o);
END_PROGRAM
