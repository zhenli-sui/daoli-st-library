PROGRAM TC_FC_DL_UnixTimeFrameToBcd
VAR
    r : BOOL;
    bcdHour_o : BYTE;
    bcdMin_o : BYTE;
    bcdSec_o : BYTE;
    nSod_o : INT;
END_VAR
r := FC_DL_UnixTimeFrameToBcd(nUnixSec := 1, nUtcOffsetH := 1, bcdHour => bcdHour_o, bcdMin => bcdMin_o, bcdSec => bcdSec_o, nSod => nSod_o);
END_PROGRAM
