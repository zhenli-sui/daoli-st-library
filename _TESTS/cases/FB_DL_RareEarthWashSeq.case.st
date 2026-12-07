PROGRAM TC_FB_DL_RareEarthWashSeq
VAR
    u : FB_DL_RareEarthWashSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rWashAcidConc := 1.0, rCrudLevel := 1.0, rCrudHiLimit := 1.0, nMaxDrainRetry := 1, tWashTime := T#100ms);
END_PROGRAM
