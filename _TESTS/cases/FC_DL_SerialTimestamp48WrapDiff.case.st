PROGRAM TC_FC_DL_SerialTimestamp48WrapDiff
VAR
    r : BOOL;
    fDeltaUs_o : REAL;
    fDeltaS_o : REAL;
    bWrapped_o : BOOL;
    bTooFar_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_SerialTimestamp48WrapDiff(nPrevHi := 1, nPrevMid := 1, nPrevLo := 1, nNowHi := 1, nNowMid := 1, nNowLo := 1, fDeltaUs => fDeltaUs_o, fDeltaS => fDeltaS_o, bWrapped => bWrapped_o, bTooFar => bTooFar_o, bOk => bOk_o);
END_PROGRAM
