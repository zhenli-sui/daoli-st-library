PROGRAM TC_FC_DL_UdsFrameSidClassify
VAR
    r : BOOL;
    nSidBase_o : INT;
    iServiceClass_o : INT;
    bSuppressRsp_o : BOOL;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_UdsFrameSidClassify(nSidRaw := 1, nSidBase => nSidBase_o, iServiceClass => iServiceClass_o, bSuppressRsp => bSuppressRsp_o, bKnown => bKnown_o);
END_PROGRAM
