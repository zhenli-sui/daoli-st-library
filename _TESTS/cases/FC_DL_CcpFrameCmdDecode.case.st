PROGRAM TC_FC_DL_CcpFrameCmdDecode
VAR
    r : BOOL;
    iCmdClass_o : INT;
    nDtoLen_o : INT;
    bNeedsMta_o : BOOL;
    bFlashPath_o : BOOL;
END_VAR
r := FC_DL_CcpFrameCmdDecode(nCmdCode := 1, nDataLen := 1, iCmdClass => iCmdClass_o, nDtoLen => nDtoLen_o, bNeedsMta => bNeedsMta_o, bFlashPath => bFlashPath_o);
END_PROGRAM
