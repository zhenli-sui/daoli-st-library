PROGRAM TC_FB_DL_RareEarthOrganicRegenSeq
VAR
    u : FB_DL_RareEarthOrganicRegenSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rAlkaliConc := 1.0, rAcidConc := 1.0, rWaterCond := 1.0, rTempPv := 1.0, rLevelPv := 1.0, bPumpFb := TRUE, bValveFbA := TRUE, bValveFbB := TRUE, nMaxRetry := 1, tStepTimeout := T#100ms);
END_PROGRAM
