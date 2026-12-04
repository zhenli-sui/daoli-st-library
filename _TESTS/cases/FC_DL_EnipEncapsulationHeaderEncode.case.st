PROGRAM TC_FC_DL_EnipEncapsulationHeaderEncode
VAR
    r : BOOL;
    abyBuf_io : ARRAY[0..23] OF BYTE;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipEncapsulationHeaderEncode(nCommand := 1, nDataLen := 1, diSession := 1, dwCtxtLo := 16#01, dwCtxtHi := 16#01, abyBuf := abyBuf_io, bBad => bBad_o);
END_PROGRAM
