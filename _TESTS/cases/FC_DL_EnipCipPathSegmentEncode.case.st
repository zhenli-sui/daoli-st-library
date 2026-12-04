PROGRAM TC_FC_DL_EnipCipPathSegmentEncode
VAR
    r : BOOL;
    abyBuf_io : ARRAY[0..3] OF BYTE;
    nLen_o : INT;
    bWide_o : BOOL;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipCipPathSegmentEncode(nKind := 1, nValue := 1, abyBuf := abyBuf_io, nLen => nLen_o, bWide => bWide_o, bBad => bBad_o);
END_PROGRAM
