PROGRAM TC_FC_DL_Dnp3LinkCtrlDecode
VAR
    r : BOOL;
    bFromMaster_o : BOOL;
    bPrimary_o : BOOL;
    bFcb_o : BOOL;
    bFcv_o : BOOL;
    bFcbValid_o : BOOL;
    nFunc_o : INT;
    bNeedAck_o : BOOL;
    bIsReset_o : BOOL;
    bIsStatusReq_o : BOOL;
    bInvalid_o : BOOL;
END_VAR
r := FC_DL_Dnp3LinkCtrlDecode(nCtrl := 1, bFromMaster => bFromMaster_o, bPrimary => bPrimary_o, bFcb => bFcb_o, bFcv => bFcv_o, bFcbValid => bFcbValid_o, nFunc => nFunc_o, bNeedAck => bNeedAck_o, bIsReset => bIsReset_o, bIsStatusReq => bIsStatusReq_o, bInvalid => bInvalid_o);
END_PROGRAM
