PROGRAM TC_FC_DL_TimeWrapFrameDiff
VAR
    r : BOOL;
    rDiff_o : REAL;
    bWrapped_o : BOOL;
    rRateHz_o : REAL;
    bBackward_o : BOOL;
END_VAR
r := FC_DL_TimeWrapFrameDiff(nNew := 1, nOld := 1, rDtS := 1.0, rDiff => rDiff_o, bWrapped => bWrapped_o, rRateHz => rRateHz_o, bBackward => bBackward_o);
END_PROGRAM
