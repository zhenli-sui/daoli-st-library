PROGRAM TC_FC_DL_IpHeaderChecksum
VAR
    r : BOOL;
    nChecksum_o : INT;
    nAccum_o : INT;
    bVerifyOk_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_IpHeaderChecksum(aHdr := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nLenBytes := 1, nChecksum => nChecksum_o, nAccum => nAccum_o, bVerifyOk => bVerifyOk_o, bOk => bOk_o);
END_PROGRAM
