PROGRAM TC_FC_DL_ModbusRegisterMapOverlapCheck
VAR
    r : BOOL;
    bOverlap_o : BOOL;
    nPairs_o : INT;
    nFirstA_o : INT;
    nFirstB_o : INT;
    nHoleRegs_o : INT;
    nLowAddr_o : INT;
    nHighAddr_o : INT;
    bDense_o : BOOL;
    bTruncated_o : BOOL;
END_VAR
r := FC_DL_ModbusRegisterMapOverlapCheck(aStart := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], aLen := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nBlocks := 1, bOverlap => bOverlap_o, nPairs => nPairs_o, nFirstA => nFirstA_o, nFirstB => nFirstB_o, nHoleRegs => nHoleRegs_o, nLowAddr => nLowAddr_o, nHighAddr => nHighAddr_o, bDense => bDense_o, bTruncated => bTruncated_o);
END_PROGRAM
