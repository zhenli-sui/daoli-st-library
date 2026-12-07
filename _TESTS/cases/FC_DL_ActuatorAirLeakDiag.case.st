PROGRAM TC_FC_DL_ActuatorAirLeakDiag
VAR
    r : BOOL;
    rTtheorS_o : REAL;
    rOverPct_o : REAL;
    bLeak_o : BOOL;
    rLeakRatePct_o : REAL;
END_VAR
r := FC_DL_ActuatorAirLeakDiag(rVolL := 1.0, rDpBar := 1.0, rQnNlMin := 1.0, rTactS := 1.0, rWarnPct := 1.0, rTtheorS => rTtheorS_o, rOverPct => rOverPct_o, bLeak => bLeak_o, rLeakRatePct => rLeakRatePct_o);
END_PROGRAM
