PROGRAM TC_FB_DL_MethanolCatReductionSeq
VAR
    u : FB_DL_MethanolCatReductionSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rH2Pct := 1.0, rH2PctMax := 1.0, rPress := 1.0, rBedTemp := 1.0, rTempRiseRate := 1.0, rWaterRate := 1.0, rWaterRateEnd := 1.0, tSoakTime := T#100ms);
END_PROGRAM
