PROGRAM TC_FB_DL_SpectroScanSeq
VAR
    u : FB_DL_SpectroScanSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, tIntegTime := T#100ms, nAccum := 1, rLampEnergy := 1.0, rRefDevMax := 1.0, rTempPv := 1.0, rTempBand := 1.0, tWarmTime := T#100ms);
END_PROGRAM
