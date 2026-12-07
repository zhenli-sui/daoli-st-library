PROGRAM TC_FC_DL_ModbusSlaveIdCollisionDetect
VAR
    r : BOOL;
    nCollisionCnt_o : INT;
    nSuspectId_o : INT;
    bCollision_o : BOOL;
    nDistinct_o : INT;
END_VAR
r := FC_DL_ModbusSlaveIdCollisionDetect(nSlaveId := 1, nFunc := 1, nBytes := 1, nFirst := 1, bSample := TRUE, bReset := TRUE, nCollisionCnt => nCollisionCnt_o, nSuspectId => nSuspectId_o, bCollision => bCollision_o, nDistinct => nDistinct_o);
END_PROGRAM
