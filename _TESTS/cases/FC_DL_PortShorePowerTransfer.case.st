PROGRAM TC_FC_DL_PortShorePowerTransfer
VAR
    r : BOOL;
    rTransferS_o : REAL;
    bSlowRamp_o : BOOL;
END_VAR
r := FC_DL_PortShorePowerTransfer(rVship := 1.0, rVshore := 1.0, rFship := 1.0, rFshore := 1.0, rPhaseDeg := 1.0, rPloadKw := 1.0, rRampKwPerS := 1.0, rTransferS => rTransferS_o, bSlowRamp => bSlowRamp_o);
END_PROGRAM
