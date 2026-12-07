PROGRAM TC_FC_DL_SimAnalogDriftInject
VAR
    r : BOOL;
    rMeas_o : REAL;
    rErrPctFs_o : REAL;
    bOutOfTol_o : BOOL;
    rNoiseNow_o : REAL;
END_VAR
r := FC_DL_SimAnalogDriftInject(rTrueVal := 1.0, rGainErrPct := 1.0, rZeroDrift := 1.0, rNoiseAmp := 1.0, rClockS := 1.0, rNoiseHz := 1.0, rSpanFs := 1.0, rMeas => rMeas_o, rErrPctFs => rErrPctFs_o, bOutOfTol => bOutOfTol_o, rNoiseNow => rNoiseNow_o);
END_PROGRAM
