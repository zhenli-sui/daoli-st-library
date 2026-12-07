PROGRAM TC_FC_DL_PackLabelRollRemainingTime
VAR
    r : BOOL;
    fMinLeft_o : REAL;
    bLow_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_PackLabelRollRemainingTime(nLabelsLeft := 1, fCycleS := 1.0, nHeads := 1, fLowMin := 1.0, fMinLeft => fMinLeft_o, bLow => bLow_o, bOk => bOk_o);
END_PROGRAM
