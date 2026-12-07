PROGRAM TC_FC_DL_HostlinkFrameFcsCheck
VAR
    r : BOOL;
    bFcsFmt_o : BOOL;
    bUnitOk_o : BOOL;
    bFrameOk_o : BOOL;
END_VAR
r := FC_DL_HostlinkFrameFcsCheck(iFrameLen := 1, iUnit := 1, iFcsHi := 1, iFcsLo := 1, bFcsFmt => bFcsFmt_o, bUnitOk => bUnitOk_o, bFrameOk => bFrameOk_o);
END_PROGRAM
