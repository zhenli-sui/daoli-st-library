PROGRAM TC_FC_DL_Cjt188FrameChecksum
VAR
    bySumPrev : BYTE;
    byDataSum : BYTE;
    byRx : BYTE;
    byRxPrev : BYTE;
    byCalc_o : BYTE;
    bMatch_o : BOOL;
    bSameAsPrev_o : BOOL;
END_VAR
FC_DL_Cjt188FrameChecksum(bySumPrev := 16#68, byDataSum := 16#20, byRx := 16#88, byRxPrev := 16#88, byCalc => byCalc_o, bMatch => bMatch_o, bSameAsPrev => bSameAsPrev_o);
END_PROGRAM
