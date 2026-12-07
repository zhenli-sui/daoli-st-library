PROGRAM TC_FB_DL_CncThermalDriftComp
VAR
    u : FB_DL_CncThermalDriftComp;
END_VAR
u(bEnable := TRUE, bReset := TRUE, fRpm := 1.0, fRatedRpm := 1.0, fKssUm := 1.0, fTauMin := 1.0, fDtS := 1.0);
END_PROGRAM
