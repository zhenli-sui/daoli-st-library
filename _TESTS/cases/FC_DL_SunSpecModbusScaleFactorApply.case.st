PROGRAM TC_FC_DL_SunSpecModbusScaleFactorApply
VAR
    r : REAL;
    bSfFallback_o : BOOL;
    nSfUsed_o : INT;
END_VAR
r := FC_DL_SunSpecModbusScaleFactorApply(rRawValue := 1.0, nScaleFactor := 1, bSfNa := TRUE, bSfFallback => bSfFallback_o, nSfUsed => nSfUsed_o);
END_PROGRAM
