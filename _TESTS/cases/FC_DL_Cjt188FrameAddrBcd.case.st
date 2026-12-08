PROGRAM TC_FC_DL_Cjt188FrameAddrBcd
VAR
    byA0 : BYTE;
    byA1 : BYTE;
    byA2 : BYTE;
    byA3 : BYTE;
    byA4 : BYTE;
    byA5 : BYTE;
    byA6 : BYTE;
    nByteOrder : INT;
    bBcdValid_o : BOOL;
    nVendorCode_o : DINT;
    nSerialNo_o : DINT;
    nBadNibble_o : INT;
END_VAR
FC_DL_Cjt188FrameAddrBcd(byA0 := 16#12, byA1 := 16#34, byA2 := 16#56, byA3 := 16#78, byA4 := 16#90, byA5 := 16#12, byA6 := 16#34, nByteOrder := 1, bBcdValid => bBcdValid_o, nVendorCode => nVendorCode_o, nSerialNo => nSerialNo_o, nBadNibble => nBadNibble_o);
END_PROGRAM
