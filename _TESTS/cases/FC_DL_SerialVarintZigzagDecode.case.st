PROGRAM TC_FC_DL_SerialVarintZigzagDecode
VAR
    r : BOOL;
    nValue_o : DINT;
    nBytesUsed_o : INT;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SerialVarintZigzagDecode(aBuf := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nStart := 1, nBufLen := 1, nValue => nValue_o, nBytesUsed => nBytesUsed_o, bOk => bOk_o);
END_PROGRAM
