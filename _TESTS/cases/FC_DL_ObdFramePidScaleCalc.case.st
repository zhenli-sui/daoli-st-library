PROGRAM TC_FC_DL_ObdFramePidScaleCalc
VAR
    r : BOOL;
    fValue_o : REAL;
    iUnitCode_o : INT;
    bSupported_o : BOOL;
END_VAR
r := FC_DL_ObdFramePidScaleCalc(nPid := 1, nA := 1, nB := 1, fValue => fValue_o, iUnitCode => iUnitCode_o, bSupported => bSupported_o);
END_PROGRAM
