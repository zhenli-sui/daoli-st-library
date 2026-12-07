PROGRAM TC_FC_DL_XcpFrameCtoDtoAddrMap
VAR
    r : BOOL;
    iKind_o : INT;
    nChannel_o : INT;
    bIsCommand_o : BOOL;
    bIsData_o : BOOL;
END_VAR
r := FC_DL_XcpFrameCtoDtoAddrMap(nPid := 1, iKind => iKind_o, nChannel => nChannel_o, bIsCommand => bIsCommand_o, bIsData => bIsData_o);
END_PROGRAM
