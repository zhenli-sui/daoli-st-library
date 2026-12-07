PROGRAM TC_FC_DL_Dnp3IinDecode
VAR
    r : BOOL;
    bBroadcast_o : BOOL;
    bClass1_o : BOOL;
    bClass2_o : BOOL;
    bClass3_o : BOOL;
    bNeedTime_o : BOOL;
    bLocalControl_o : BOOL;
    bDeviceTrouble_o : BOOL;
    bRestart_o : BOOL;
    bFuncUnsupported_o : BOOL;
    bObjUnknown_o : BOOL;
    bParamError_o : BOOL;
    bEventOverflow_o : BOOL;
    bBusy_o : BOOL;
    bConfigCorrupt_o : BOOL;
    nSevHint_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_Dnp3IinDecode(nIin1 := 1, nIin2 := 1, bBroadcast => bBroadcast_o, bClass1 => bClass1_o, bClass2 => bClass2_o, bClass3 => bClass3_o, bNeedTime => bNeedTime_o, bLocalControl => bLocalControl_o, bDeviceTrouble => bDeviceTrouble_o, bRestart => bRestart_o, bFuncUnsupported => bFuncUnsupported_o, bObjUnknown => bObjUnknown_o, bParamError => bParamError_o, bEventOverflow => bEventOverflow_o, bBusy => bBusy_o, bConfigCorrupt => bConfigCorrupt_o, nSevHint => nSevHint_o, bOk => bOk_o);
END_PROGRAM
