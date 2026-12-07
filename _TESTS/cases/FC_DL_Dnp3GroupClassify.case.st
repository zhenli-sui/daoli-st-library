PROGRAM TC_FC_DL_Dnp3GroupClassify
VAR
    r : BOOL;
    nClassId_o : INT;
    nWidthBytes_o : INT;
    bBitPacked_o : BOOL;
    bHasEvent_o : BOOL;
    bKnown_o : BOOL;
END_VAR
r := FC_DL_Dnp3GroupClassify(nGroup := 1, nVariation := 1, nClassId => nClassId_o, nWidthBytes => nWidthBytes_o, bBitPacked => bBitPacked_o, bHasEvent => bHasEvent_o, bKnown => bKnown_o);
END_PROGRAM
