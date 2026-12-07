PROGRAM TC_FC_DL_UdsFrameNegativeRespDecode
VAR
    r : BOOL;
    iActionClass_o : INT;
    nBackoffMs_o : INT;
    bPending_o : BOOL;
    bFatal_o : BOOL;
END_VAR
r := FC_DL_UdsFrameNegativeRespDecode(nNrc := 1, nAttempt := 1, iActionClass => iActionClass_o, nBackoffMs => nBackoffMs_o, bPending => bPending_o, bFatal => bFatal_o);
END_PROGRAM
