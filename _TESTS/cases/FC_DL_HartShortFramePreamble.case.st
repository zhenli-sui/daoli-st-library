PROGRAM TC_FC_DL_HartShortFramePreamble
VAR
    byDelim : BYTE;
    nPreamble : INT;
    nPollAddr : INT;
    bPreOk_o : BOOL;
    nFrameType_o : INT;
    bBurst_o : BOOL;
    nAddrOut_o : INT;
END_VAR
FC_DL_HartShortFramePreamble(byDelim := 16#82, nPreamble := 8, nPollAddr := 3, bPreOk => bPreOk_o, nFrameType => nFrameType_o, bBurst => bBurst_o, nAddrOut => nAddrOut_o);
END_PROGRAM
