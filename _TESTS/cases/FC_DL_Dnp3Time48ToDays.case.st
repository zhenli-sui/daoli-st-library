PROGRAM TC_FC_DL_Dnp3Time48ToDays
VAR
    r : BOOL;
    nDay_o : DINT;
    nMsOfDay_o : DINT;
    nHour_o : INT;
    nMin_o : INT;
    nSec_o : INT;
    bNotSet_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_Dnp3Time48ToDays(aBuf := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nDay => nDay_o, nMsOfDay => nMsOfDay_o, nHour => nHour_o, nMin => nMin_o, nSec => nSec_o, bNotSet => bNotSet_o, bOk => bOk_o);
END_PROGRAM
