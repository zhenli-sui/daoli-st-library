PROGRAM TC_FC_DL_FaultModeEffectLookup
VAR
    r : INT;
    nLocalEff_o : INT;
    nSysEff_o : INT;
    nDetect_o : INT;
    bStopNow_o : BOOL;
    bFound_o : BOOL;
END_VAR
r := FC_DL_FaultModeEffectLookup(nDevClass := 1, nMode := 1, nLocalEff => nLocalEff_o, nSysEff => nSysEff_o, nDetect => nDetect_o, bStopNow => bStopNow_o, bFound => bFound_o);
END_PROGRAM
