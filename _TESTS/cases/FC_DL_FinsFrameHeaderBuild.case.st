PROGRAM TC_FC_DL_FinsFrameHeaderBuild
VAR
    r : BOOL;
    iLen_o : INT;
    bIsCmd_o : BOOL;
    bNeedRsp_o : BOOL;
    bValidHdr_o : BOOL;
END_VAR
r := FC_DL_FinsFrameHeaderBuild(byIcf := 16#01, byGct := 16#01, byRna := 16#01, byDa2 := 16#01, bySa1 := 16#01, bySid := 16#01, iLen => iLen_o, bIsCmd => bIsCmd_o, bNeedRsp => bNeedRsp_o, bValidHdr => bValidHdr_o);
END_PROGRAM
