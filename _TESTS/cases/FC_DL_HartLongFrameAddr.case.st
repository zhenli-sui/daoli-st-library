PROGRAM TC_FC_DL_HartLongFrameAddr
VAR
    byAddr : BYTE;
    bFromMaster_o : BOOL;
    bBurst_o : BOOL;
    nMasterNo_o : INT;
    nSlaveAddr_o : INT;
    bBroadcast_o : BOOL;
END_VAR
FC_DL_HartLongFrameAddr(byAddr := 16#85, bFromMaster => bFromMaster_o, bBurst => bBurst_o, nMasterNo => nMasterNo_o, nSlaveAddr => nSlaveAddr_o, bBroadcast => bBroadcast_o);
END_PROGRAM
