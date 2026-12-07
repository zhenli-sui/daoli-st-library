PROGRAM TC_FC_DL_AlarmFatigueIndexCalc
VAR
    r : BOOL;
    fPerHourPerOp_o : REAL;
    fFatigueIndex_o : REAL;
    bRateHigh_o : BOOL;
    bOverloaded_o : BOOL;
END_VAR
r := FC_DL_AlarmFatigueIndexCalc(fAlarmCount := 1.0, fShiftHours := 1.0, nOperators := 1, fMedianAckS := 1.0, fPerHourPerOp => fPerHourPerOp_o, fFatigueIndex => fFatigueIndex_o, bRateHigh => bRateHigh_o, bOverloaded => bOverloaded_o);
END_PROGRAM
