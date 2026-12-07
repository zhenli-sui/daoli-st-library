PROGRAM TC_FC_DL_ModbusReadWriteMultipleSplit
VAR
    r : BOOL;
    nReadAddr_o : INT;
    nReadQty_o : INT;
    nWriteAddr_o : INT;
    nWriteQty_o : INT;
    nByteCnt_o : INT;
    nValOff_o : INT;
    bQtyMatch_o : BOOL;
    bLenMatch_o : BOOL;
    bRangeOk_o : BOOL;
    nBadField_o : INT;
END_VAR
r := FC_DL_ModbusReadWriteMultipleSplit(aPdu := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nLen := 1, nReadAddr => nReadAddr_o, nReadQty => nReadQty_o, nWriteAddr => nWriteAddr_o, nWriteQty => nWriteQty_o, nByteCnt => nByteCnt_o, nValOff => nValOff_o, bQtyMatch => bQtyMatch_o, bLenMatch => bLenMatch_o, bRangeOk => bRangeOk_o, nBadField => nBadField_o);
END_PROGRAM
