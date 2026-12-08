PROGRAM TC_FC_DL_AsrsStackerForkDepthGate
VAR
    rExtendMm : REAL;
    nSlotDepth : INT;
    nTargetDepth : INT;
    bFrontOccup : BOOL;
    bRearOccup : BOOL;
    rDepthPitch : REAL;
    nVerdict_o : INT;
    bReachOk_o : BOOL;
    nBlockCount_o : INT;
END_VAR
FC_DL_AsrsStackerForkDepthGate(rExtendMm := 2420.0, nSlotDepth := 2, nTargetDepth := 2, bFrontOccup := TRUE, bRearOccup := FALSE, rDepthPitch := 1200.0, nVerdict => nVerdict_o, bReachOk => bReachOk_o, nBlockCount => nBlockCount_o);
END_PROGRAM
