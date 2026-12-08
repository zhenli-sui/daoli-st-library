PROGRAM TC_FC_DL_DpSapFrameClassify
VAR
    bySap : BYTE;
    nSap_o : INT;
    nClass_o : INT;
    bDefault_o : BOOL;
    bCyclic_o : BOOL;
END_VAR
FC_DL_DpSapFrameClassify(bySap := 16#37, nSap => nSap_o, nClass => nClass_o, bDefault => bDefault_o, bCyclic => bCyclic_o);
END_PROGRAM
