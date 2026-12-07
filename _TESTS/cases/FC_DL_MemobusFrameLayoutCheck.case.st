PROGRAM TC_FC_DL_MemobusFrameLayoutCheck
VAR
    r : BOOL;
    iRspLen_o : INT;
    bBroadcast_o : BOOL;
    bLayoutOk_o : BOOL;
END_VAR
r := FC_DL_MemobusFrameLayoutCheck(bySlave := 16#01, byFunc := 16#01, iQty := 1, iFrameLen := 1, iRspLen => iRspLen_o, bBroadcast => bBroadcast_o, bLayoutOk => bLayoutOk_o);
END_PROGRAM
