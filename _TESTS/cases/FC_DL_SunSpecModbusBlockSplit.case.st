PROGRAM TC_FC_DL_SunSpecModbusBlockSplit
VAR
    r : INT;
    anStart_o : ARRAY[1..8] OF INT;
    anLen_o : ARRAY[1..8] OF INT;
    bTooLong_o : BOOL;
END_VAR
r := FC_DL_SunSpecModbusBlockSplit(nBaseAddr := 1, nTotalLen := 1, nMaxPer := 1, nAlign := 1, anStart => anStart_o, anLen => anLen_o, bTooLong => bTooLong_o);
END_PROGRAM
