PROGRAM TC_FC_DL_HartCmdFrameClassify
VAR
    byCmd : BYTE;
    bWriteCmd : BOOL;
    nClass_o : INT;
    bReadOnly_o : BOOL;
    nRespLenHint_o : INT;
END_VAR
FC_DL_HartCmdFrameClassify(byCmd := 16#0D, bWriteCmd := FALSE, nClass => nClass_o, bReadOnly => bReadOnly_o, nRespLenHint => nRespLenHint_o);
END_PROGRAM
