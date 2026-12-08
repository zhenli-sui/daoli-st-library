PROGRAM TC_FC_DL_Cjt188CtrlFrameClassify
VAR
    byCtrl : BYTE;
    bFromSlave_o : BOOL;
    nFunc_o : INT;
    bException_o : BOOL;
    nLowBits_o : INT;
END_VAR
FC_DL_Cjt188CtrlFrameClassify(byCtrl := 16#91, bFromSlave => bFromSlave_o, nFunc => nFunc_o, bException => bException_o, nLowBits => nLowBits_o);
END_PROGRAM
