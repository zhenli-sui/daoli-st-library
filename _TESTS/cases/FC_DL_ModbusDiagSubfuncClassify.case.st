PROGRAM TC_FC_DL_ModbusDiagSubfuncClassify
VAR
    r : BOOL;
    nClass_o : INT;
    bChangeState_o : BOOL;
    bCounterRead_o : BOOL;
    bDangerous_o : BOOL;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_ModbusDiagSubfuncClassify(nSub := 1, nClass => nClass_o, bChangeState => bChangeState_o, bCounterRead => bCounterRead_o, bDangerous => bDangerous_o, bKnown => bKnown_o);
END_PROGRAM
