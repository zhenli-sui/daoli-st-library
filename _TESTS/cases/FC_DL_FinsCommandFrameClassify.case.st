PROGRAM TC_FC_DL_FinsCommandFrameClassify
VAR
    r : BOOL;
    iClass_o : INT;
    iMinData_o : INT;
    bWrite_o : BOOL;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_FinsCommandFrameClassify(byMain := 16#01, bySub := 16#01, iClass => iClass_o, iMinData => iMinData_o, bWrite => bWrite_o, bKnown => bKnown_o);
END_PROGRAM
