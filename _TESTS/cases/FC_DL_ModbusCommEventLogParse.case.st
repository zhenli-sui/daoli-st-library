PROGRAM TC_FC_DL_ModbusCommEventLogParse
VAR
    r : BOOL;
    bValid_o : BOOL;
    nEventCount_o : INT;
    nMsgCount_o : INT;
    nLogCnt_o : INT;
    nRecvCnt_o : INT;
    nSentCnt_o : INT;
    nExcCnt_o : INT;
    nListenOnly_o : INT;
    nAddrErr_o : INT;
    nBusyErr_o : INT;
    bTruncated_o : BOOL;
END_VAR
r := FC_DL_ModbusCommEventLogParse(aPdu := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nLen := 1, bValid => bValid_o, nEventCount => nEventCount_o, nMsgCount => nMsgCount_o, nLogCnt => nLogCnt_o, nRecvCnt => nRecvCnt_o, nSentCnt => nSentCnt_o, nExcCnt => nExcCnt_o, nListenOnly => nListenOnly_o, nAddrErr => nAddrErr_o, nBusyErr => nBusyErr_o, bTruncated => bTruncated_o);
END_PROGRAM
