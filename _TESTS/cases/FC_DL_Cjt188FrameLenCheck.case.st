PROGRAM TC_FC_DL_Cjt188FrameLenCheck
VAR
    byL : BYTE;
    nRxLen : INT;
    byEndByte : BYTE;
    nExpectLen_o : INT;
    nDelta_o : INT;
    bLenOk_o : BOOL;
    bEndOk_o : BOOL;
END_VAR
FC_DL_Cjt188FrameLenCheck(byL := 16#10, nRxLen := 28, byEndByte := 16#16, nExpectLen => nExpectLen_o, nDelta => nDelta_o, bLenOk => bLenOk_o, bEndOk => bEndOk_o);
END_PROGRAM
