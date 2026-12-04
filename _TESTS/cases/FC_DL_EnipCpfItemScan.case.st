PROGRAM TC_FC_DL_EnipCpfItemScan
VAR
    r : BOOL;
    abyBuf_io : ARRAY[0..511] OF BYTE;
    nItemCount_o : INT;
    nDataType_o : INT;
    nDataOffset_o : INT;
    nDataLen_o : DINT;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipCpfItemScan(nBufLen := 1, abyBuf := abyBuf_io, nItemCount => nItemCount_o, nDataType => nDataType_o, nDataOffset => nDataOffset_o, nDataLen => nDataLen_o, bBad => bBad_o);
END_PROGRAM
