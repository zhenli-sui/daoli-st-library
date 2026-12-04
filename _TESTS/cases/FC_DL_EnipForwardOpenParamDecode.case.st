PROGRAM TC_FC_DL_EnipForwardOpenParamDecode
VAR
    r : BOOL;
    abyBuf_io : ARRAY[0..15] OF BYTE;
    nPriority_o : INT;
    nTickBits_o : INT;
    diRpiUs_o : DINT;
    nTimeoutMul_o : INT;
    diTimeoutUs_o : DINT;
    diOTConnId_o : DINT;
    diTOConnId_o : DINT;
    nSerial_o : INT;
    nOTSize_o : INT;
    nTOSize_o : INT;
    bTimeoutOutOfRange_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipForwardOpenParamDecode(nBaseUs := 1, abyBuf := abyBuf_io, nPriority => nPriority_o, nTickBits => nTickBits_o, diRpiUs => diRpiUs_o, nTimeoutMul => nTimeoutMul_o, diTimeoutUs => diTimeoutUs_o, diOTConnId => diOTConnId_o, diTOConnId => diTOConnId_o, nSerial => nSerial_o, nOTSize => nOTSize_o, nTOSize => nTOSize_o, bTimeoutOutOfRange => bTimeoutOutOfRange_o, bBad => bBad_o);
END_PROGRAM
