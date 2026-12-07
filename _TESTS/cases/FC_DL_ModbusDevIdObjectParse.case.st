PROGRAM TC_FC_DL_ModbusDevIdObjectParse
VAR
    r : BOOL;
    bStructOk_o : BOOL;
    nObjCount_o : INT;
    nNextId_o : INT;
    bMore_o : BOOL;
    nStdMask_o : INT;
    nFirstOff_o : INT;
    nBadAt_o : INT;
END_VAR
r := FC_DL_ModbusDevIdObjectParse(aPdu := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nLen := 1, nFirstObj := 1, bStructOk => bStructOk_o, nObjCount => nObjCount_o, nNextId => nNextId_o, bMore => bMore_o, nStdMask => nStdMask_o, nFirstOff => nFirstOff_o, nBadAt => nBadAt_o);
END_PROGRAM
