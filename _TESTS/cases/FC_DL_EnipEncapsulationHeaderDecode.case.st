PROGRAM TC_FC_DL_EnipEncapsulationHeaderDecode
VAR
    r : BOOL;
    abyBuf_io : ARRAY[0..23] OF BYTE;
    nCommand_o : INT;
    diDataLen_o : DINT;
    diSession_o : DINT;
    diStatus_o : DINT;
    dwCtxtLo_o : DWORD;
    dwCtxtHi_o : DWORD;
    nPayloadLen_o : DINT;
    bComplete_o : BOOL;
    bUnknownCmd_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipEncapsulationHeaderDecode(nRecvLen := 1, abyBuf := abyBuf_io, nCommand => nCommand_o, diDataLen => diDataLen_o, diSession => diSession_o, diStatus => diStatus_o, dwCtxtLo => dwCtxtLo_o, dwCtxtHi => dwCtxtHi_o, nPayloadLen => nPayloadLen_o, bComplete => bComplete_o, bUnknownCmd => bUnknownCmd_o, bBad => bBad_o);
END_PROGRAM
