PROGRAM TC_FC_DL_PelletMillThroughputCalc
VAR
    r : REAL;
    bValid_o : BOOL;
    rThroughput_o : REAL;
    rOpenAreaPct_o : REAL;
    rSpecificOutput_o : REAL;
    bDeviationAlarm_o : BOOL;
    rDailyEstimate_o : REAL;
END_VAR
r := FC_DL_PelletMillThroughputCalc(rBeltWeight := 1.0, rBeltSpeed := 1.0, rDieHoleCount := 1, rDieHoleDia := 1.0, rDieWidth := 1.0, rBulkDensity := 1.0, bValid => bValid_o, rThroughput => rThroughput_o, rOpenAreaPct => rOpenAreaPct_o, rSpecificOutput => rSpecificOutput_o, bDeviationAlarm => bDeviationAlarm_o, rDailyEstimate => rDailyEstimate_o);
END_PROGRAM
