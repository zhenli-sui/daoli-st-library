PROGRAM TC_FC_DL_McDeviceCodeFrameDecode
VAR
    r : BOOL;
    byAddrL_o : BYTE;
    byAddrM_o : BYTE;
    byAddrH_o : BYTE;
    iMaxNum_o : INT;
    bBitDev_o : BOOL;
    bInRange_o : BOOL;
END_VAR
r := FC_DL_McDeviceCodeFrameDecode(byCode := 16#01, iNumber := 1, byAddrL => byAddrL_o, byAddrM => byAddrM_o, byAddrH => byAddrH_o, iMaxNum => iMaxNum_o, bBitDev => bBitDev_o, bInRange => bInRange_o);
END_PROGRAM
