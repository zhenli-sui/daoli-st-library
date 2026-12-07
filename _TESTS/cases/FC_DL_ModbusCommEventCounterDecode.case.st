PROGRAM TC_FC_DL_ModbusCommEventCounterDecode
VAR
    r : BOOL;
    bBusy_o : BOOL;
    nCount_o : INT;
    nDelta_o : INT;
    bWrapped_o : BOOL;
    bAdvanced_o : BOOL;
    bValid_o : BOOL;
END_VAR
r := FC_DL_ModbusCommEventCounterDecode(aPdu := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nLen := 1, nPrev := 1, bBusy => bBusy_o, nCount => nCount_o, nDelta => nDelta_o, bWrapped => bWrapped_o, bAdvanced => bAdvanced_o, bValid => bValid_o);
END_PROGRAM
