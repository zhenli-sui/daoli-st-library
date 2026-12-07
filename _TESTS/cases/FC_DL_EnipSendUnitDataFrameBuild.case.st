PROGRAM TC_FC_DL_EnipSendUnitDataFrameBuild
VAR
    r : BOOL;
    abyData_io : ARRAY[0..255] OF BYTE;
    abyFrame_io : ARRAY[0..383] OF BYTE;
    nFrameLen_o : DINT;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipSendUnitDataFrameBuild(diSession := 1, dwCtxtLo := 16#01, dwCtxtHi := 16#01, diConnId := 1, nSeq := 1, nTimeout := 1, nDataLen := 1, abyData := abyData_io, abyFrame := abyFrame_io, nFrameLen => nFrameLen_o, bBad => bBad_o);
END_PROGRAM
