PROGRAM TC_FC_DL_HartStatusFrameBits
VAR
    byStat0 : BYTE;
    byStat1 : BYTE;
    bPvSaturated_o : BOOL;
    bCurSat_o : BOOL;
    bFixedCur_o : BOOL;
    bCommErr_o : BOOL;
    bCmdErr_o : BOOL;
    bDevMal_o : BOOL;
    bUsable_o : BOOL;
END_VAR
FC_DL_HartStatusFrameBits(byStat0 := 16#80, byStat1 := 16#00, bPvSaturated => bPvSaturated_o, bCurSat => bCurSat_o, bFixedCur => bFixedCur_o, bCommErr => bCommErr_o, bCmdErr => bCmdErr_o, bDevMal => bDevMal_o, bUsable => bUsable_o);
END_PROGRAM
