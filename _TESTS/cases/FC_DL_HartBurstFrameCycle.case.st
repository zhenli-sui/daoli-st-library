PROGRAM TC_FC_DL_HartBurstFrameCycle
VAR
    rPeriodSec : REAL;
    rElapsedSec : REAL;
    nMissAllow : INT;
    bFrameDue_o : BOOL;
    rUntilDueSec_o : REAL;
    bLinkLost_o : BOOL;
END_VAR
FC_DL_HartBurstFrameCycle(rPeriodSec := 1.0, rElapsedSec := 1.2, nMissAllow := 3, bFrameDue => bFrameDue_o, rUntilDueSec => rUntilDueSec_o, bLinkLost => bLinkLost_o);
END_PROGRAM
