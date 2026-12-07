PROGRAM TC_FC_DL_PtpSyncFrameDecode
VAR
    r : BOOL;
    nMsgType_o : INT;
    nVersion_o : INT;
    nMsgLen_o : INT;
    nDomain_o : INT;
    bTwoStep_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_PtpSyncFrameDecode(rBuf := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nMsgType => nMsgType_o, nVersion => nVersion_o, nMsgLen => nMsgLen_o, nDomain => nDomain_o, bTwoStep => bTwoStep_o, bValid => bValid_o);
END_PROGRAM
