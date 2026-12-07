PROGRAM TC_FC_DL_EnipCpfItemHeaderEncode
VAR
    r : BOOL;
    abyBuf_io : ARRAY[0..3] OF BYTE;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipCpfItemHeaderEncode(nTypeId := 1, nDataLen := 1, abyBuf := abyBuf_io, bBad => bBad_o);
END_PROGRAM
