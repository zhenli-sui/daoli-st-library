PROGRAM TC_FC_DL_HostlinkFrameEndCodeMap
VAR
    r : BOOL;
    iSev_o : INT;
    iAction_o : INT;
    bReport_o : BOOL;
END_VAR
r := FC_DL_HostlinkFrameEndCodeMap(byEnd := 16#01, iSev => iSev_o, iAction => iAction_o, bReport => bReport_o);
END_PROGRAM
