PROGRAM TC_FC_DL_SimSensorFaultScan
VAR
    r : BOOL;
    rPv_o : REAL;
    bWireBreak_o : BOOL;
    bOverRange_o : BOOL;
    bJump_o : BOOL;
    nFaultCode_o : INT;
END_VAR
r := FC_DL_SimSensorFaultScan(rRawMa := 1.0, rRangeLo := 1.0, rRangeHi := 1.0, rLastPv := 1.0, rJumpLim := 1.0, rPv => rPv_o, bWireBreak => bWireBreak_o, bOverRange => bOverRange_o, bJump => bJump_o, nFaultCode => nFaultCode_o);
END_PROGRAM
