PROGRAM TC_FC_DL_XcpFrameCmdDecode
VAR
    r : BOOL;
    iCmdClass_o : INT;
    bNeedsMta_o : BOOL;
    nMinLen_o : INT;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_XcpFrameCmdDecode(nCmdCode := 1, iCmdClass => iCmdClass_o, bNeedsMta => bNeedsMta_o, nMinLen => nMinLen_o, bKnown => bKnown_o);
END_PROGRAM
