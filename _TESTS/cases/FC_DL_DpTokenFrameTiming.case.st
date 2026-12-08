PROGRAM TC_FC_DL_DpTokenFrameTiming
VAR
    nBaudKbit : INT;
    nStations : INT;
    nFrameBytes : INT;
    rTsdrMs : REAL;
    rProcMs : REAL;
    rWatchdogMs : REAL;
    rBitTimeUs_o : REAL;
    rTtrMs_o : REAL;
    bWdgFit_o : BOOL;
END_VAR
FC_DL_DpTokenFrameTiming(nBaudKbit := 1500, nStations := 3, nFrameBytes := 64, rTsdrMs := 0.1, rProcMs := 0.5, rWatchdogMs := 20.0, rBitTimeUs => rBitTimeUs_o, rTtrMs => rTtrMs_o, bWdgFit => bWdgFit_o);
END_PROGRAM
