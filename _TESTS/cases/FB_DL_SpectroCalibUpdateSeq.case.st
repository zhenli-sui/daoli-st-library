PROGRAM TC_FB_DL_SpectroCalibUpdateSeq
VAR
    u : FB_DL_SpectroCalibUpdateSeq;
END_VAR
u(bEnable := TRUE, bTrigger := TRUE, bReset := TRUE, rLabValue := 1.0, rPredValue := 1.0, nSampleCount := 1, nRebuildCount := 1, rSlopeLimit := 1.0, rInterceptLimit := 1.0, rPairRateMin := 1.0);
END_PROGRAM
