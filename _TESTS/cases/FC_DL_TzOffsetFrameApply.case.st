PROGRAM TC_FC_DL_TzOffsetFrameApply
VAR
    r : BOOL;
    nLocalH_o : INT;
    nLocalM_o : INT;
    nLocalS_o : INT;
    nDayShift_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_TzOffsetFrameApply(nUtcH := 1, nUtcM := 1, nUtcS := 1, nQuarterOffset := 1, nLocalH => nLocalH_o, nLocalM => nLocalM_o, nLocalS => nLocalS_o, nDayShift => nDayShift_o, bValid => bValid_o);
END_PROGRAM
