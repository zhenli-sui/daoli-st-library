PROGRAM TC_FC_DL_EnipSendRrDataFrameBuild
VAR
    r : BOOL;
    abyCip_io : ARRAY[0..255] OF BYTE;
    abyFrame_io : ARRAY[0..383] OF BYTE;
    nFrameLen_o : DINT;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipSendRrDataFrameBuild(diSession := 1, dwCtxtLo := 16#01, dwCtxtHi := 16#01, nTimeout := 1, nCipLen := 1, abyCip := abyCip_io, abyFrame := abyFrame_io, nFrameLen => nFrameLen_o, bBad => bBad_o);
END_PROGRAM
