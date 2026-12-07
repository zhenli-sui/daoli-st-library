PROGRAM TC_FC_DL_ModbusRegEngLinearMap
VAR
    r : BOOL;
    fEng_o : REAL;
    bUnder_o : BOOL;
    bOver_o : BOOL;
    bOk_o : BOOL;
END_VAR
r := FC_DL_ModbusRegEngLinearMap(nRaw := 1, nRawMin := 1, nRawMax := 1, fEngMin := 1.0, fEngMax := 1.0, fEng => fEng_o, bUnder => bUnder_o, bOver => bOver_o, bOk => bOk_o);
END_PROGRAM
