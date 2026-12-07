PROGRAM TC_FC_DL_SimLinkDropWindow
VAR
    r : BOOL;
    bLinkUp_o : BOOL;
    rPhaseS_o : REAL;
    rAvail_o : REAL;
    rNextDropS_o : REAL;
END_VAR
r := FC_DL_SimLinkDropWindow(rClockS := 1.0, rMtbfS := 1.0, rMttrS := 1.0, rPhaseOffS := 1.0, bLinkUp => bLinkUp_o, rPhaseS => rPhaseS_o, rAvail => rAvail_o, rNextDropS => rNextDropS_o);
END_PROGRAM
