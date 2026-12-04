PROGRAM TC_FC_DL_EnipListIdentityReplyParse
VAR
    r : BOOL;
    abyBuf_io : ARRAY[0..255] OF BYTE;
    abyName_io : ARRAY[0..31] OF BYTE;
    nVendorId_o : INT;
    nDeviceType_o : INT;
    nProductCode_o : INT;
    nRevMajor_o : INT;
    nRevMinor_o : INT;
    diSerial_o : DINT;
    nIpAddrBE_o : DWORD;
    nPortBE_o : INT;
    nNameLen_o : INT;
    bBad_o : BOOL;
END_VAR
r := FC_DL_EnipListIdentityReplyParse(nLen := 1, abyBuf := abyBuf_io, abyName := abyName_io, nVendorId => nVendorId_o, nDeviceType => nDeviceType_o, nProductCode => nProductCode_o, nRevMajor => nRevMajor_o, nRevMinor => nRevMinor_o, diSerial => diSerial_o, nIpAddrBE => nIpAddrBE_o, nPortBE => nPortBE_o, nNameLen => nNameLen_o, bBad => bBad_o);
END_PROGRAM
