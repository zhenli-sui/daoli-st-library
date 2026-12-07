PROGRAM TC_FC_DL_SnmpBerTlvFrameScan
VAR
    r : BOOL;
    byTag_o : BYTE;
    nLen_o : DINT;
    nHdrLen_o : INT;
    bComplete_o : BOOL;
    bLongForm_o : BOOL;
END_VAR
r := FC_DL_SnmpBerTlvFrameScan(rBuf := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nAvail := 1, byTag => byTag_o, nLen => nLen_o, nHdrLen => nHdrLen_o, bComplete => bComplete_o, bLongForm => bLongForm_o);
END_PROGRAM
