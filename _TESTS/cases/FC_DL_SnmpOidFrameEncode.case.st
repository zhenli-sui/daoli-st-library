PROGRAM TC_FC_DL_SnmpOidFrameEncode
VAR
    r : BOOL;
    byB0_o : BYTE;
    byB1_o : BYTE;
    byB2_o : BYTE;
    byB3_o : BYTE;
    nBytes_o : INT;
    bValid_o : BOOL;
END_VAR
r := FC_DL_SnmpOidFrameEncode(nSubId := 1, byB0 => byB0_o, byB1 => byB1_o, byB2 => byB2_o, byB3 => byB3_o, nBytes => nBytes_o, bValid => bValid_o);
END_PROGRAM
