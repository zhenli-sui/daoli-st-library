PROGRAM TC_FC_DL_SimBatchCycleDriver
VAR
    r : BOOL;
    nBatchId_o : DINT;
    nStation_o : INT;
    bDwell_o : BOOL;
    rProgressPct_o : REAL;
    rStationPhase_o : REAL;
END_VAR
r := FC_DL_SimBatchCycleDriver(rClockS := 1.0, rCycleS := 1.0, nStations := 1, rDwellPct := 1.0, nBatchId => nBatchId_o, nStation => nStation_o, bDwell => bDwell_o, rProgressPct => rProgressPct_o, rStationPhase => rStationPhase_o);
END_PROGRAM
