PROGRAM TC_FC_DL_McAtcArmInterlock
VAR
    bUnclampDone : BOOL;
    bMagStill : BOOL;
    bSpindleZero : BOOL;
    bDoorClosed : BOOL;
    bNoReq2 : BOOL;
    bPermit_o : BOOL;
    nDenyCode_o : INT;
END_VAR
FC_DL_McAtcArmInterlock(bUnclampDone := TRUE, bMagStill := TRUE, bSpindleZero := FALSE, bDoorClosed := TRUE, bNoReq2 := TRUE, bPermit => bPermit_o, nDenyCode => nDenyCode_o);
END_PROGRAM
