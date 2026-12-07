PROGRAM TC_FC_DL_UdsFrameMultiFrameSeq
VAR
    r : BOOL;
    nSeqNo_o : INT;
    nFrameCount_o : INT;
    nFcNeeded_o : INT;
    bSnWrap_o : BOOL;
    bLenExceed_o : BOOL;
END_VAR
r := FC_DL_UdsFrameMultiFrameSeq(nFrameIndex := 1, nTotalLen := 1, nBlockSize := 1, nStMinMs := 1, nSeqNo => nSeqNo_o, nFrameCount => nFrameCount_o, nFcNeeded => nFcNeeded_o, bSnWrap => bSnWrap_o, bLenExceed => bLenExceed_o);
END_PROGRAM
