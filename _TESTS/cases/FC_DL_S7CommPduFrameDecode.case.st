PROGRAM TC_FC_DL_S7CommPduFrameDecode
VAR
    r : BOOL;
    bProtoOk_o : BOOL;
    bLenOk_o : BOOL;
    iDiff_o : INT;
END_VAR
r := FC_DL_S7CommPduFrameDecode(byProto := 16#01, byRosctr := 16#01, iParamLen := 1, iDataLen := 1, iTotalLen := 1, bProtoOk => bProtoOk_o, bLenOk => bLenOk_o, iDiff => iDiff_o);
END_PROGRAM
