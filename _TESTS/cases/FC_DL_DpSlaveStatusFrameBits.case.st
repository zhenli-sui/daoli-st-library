PROGRAM TC_FC_DL_DpSlaveStatusFrameBits
VAR
    bySta1 : BYTE;
    bySta2 : BYTE;
    bPrmReq_o : BOOL;
    bCfgErr_o : BOOL;
    bDiagValid_o : BOOL;
    bFrozen_o : BOOL;
    bForceMode_o : BOOL;
    bStaticDiag_o : BOOL;
    bClearReq_o : BOOL;
END_VAR
FC_DL_DpSlaveStatusFrameBits(bySta1 := 16#42, bySta2 := 16#00, bPrmReq => bPrmReq_o, bCfgErr => bCfgErr_o, bDiagValid => bDiagValid_o, bFrozen => bFrozen_o, bForceMode => bForceMode_o, bStaticDiag => bStaticDiag_o, bClearReq => bClearReq_o);
END_PROGRAM
