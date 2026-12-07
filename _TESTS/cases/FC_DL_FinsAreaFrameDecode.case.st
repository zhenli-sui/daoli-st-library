PROGRAM TC_FC_DL_FinsAreaFrameDecode
VAR
    r : BOOL;
    iAreaId_o : INT;
    iMaxWord_o : INT;
    bKnown_o : BOOL;
    bInRange_o : BOOL;
END_VAR
r := FC_DL_FinsAreaFrameDecode(byArea := 16#01, iAddr := 1, iCount := 1, iAreaId => iAreaId_o, iMaxWord => iMaxWord_o, bKnown => bKnown_o, bInRange => bInRange_o);
END_PROGRAM
