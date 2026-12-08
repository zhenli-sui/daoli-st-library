PROGRAM TC_FC_DL_BacnetSegmentFrameReassemble
VAR
    bSeg : BOOL;
    bMore : BOOL;
    nSeqNo : INT;
    nExpectSeq : INT;
    nGotCount : INT;
    bComplete_o : BOOL;
    nNextSeq_o : INT;
    bSeqOk_o : BOOL;
    nTotalHint_o : INT;
END_VAR
FC_DL_BacnetSegmentFrameReassemble(bSeg := TRUE, bMore := FALSE, nSeqNo := 3, nExpectSeq := 3, nGotCount := 3, bComplete => bComplete_o, nNextSeq => nNextSeq_o, bSeqOk => bSeqOk_o, nTotalHint => nTotalHint_o);
END_PROGRAM
