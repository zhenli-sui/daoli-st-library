PROGRAM TC_FC_DL_PelletMillPowerLoadCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rActivePower_o : REAL;
    rLoadPct_o : REAL;
    rKwhPerTon_o : REAL;
    nDiagCode_o : INT;
    bDiagAlarm_o : BOOL;
END_VAR
r := FC_DL_PelletMillPowerLoadCalc(rVoltage := 1.0, rCurrent := 1.0, rPowerFactor := 1.0, rThroughput := 1.0, rRatedPower := 1.0, rThroughputMin := 1.0, bValid => bValid_o, rActivePower => rActivePower_o, rLoadPct => rLoadPct_o, rKwhPerTon => rKwhPerTon_o, nDiagCode => nDiagCode_o, bDiagAlarm => bDiagAlarm_o);
END_PROGRAM
