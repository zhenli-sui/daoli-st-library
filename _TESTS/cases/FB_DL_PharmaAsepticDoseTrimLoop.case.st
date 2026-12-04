PROGRAM TC_FB_DL_PharmaAsepticDoseTrimLoop
VAR
    u : FB_DL_PharmaAsepticDoseTrimLoop;
END_VAR
u(bRun := TRUE, bNewVial := TRUE, rWeightMg := 1.0, rTargetMg := 1.0, rTolPct := 1.0, rGainMmPerMg := 1.0, rStepMaxMm := 1.0, rStrokeInit := 1.0, rStrokeMin := 1.0, rStrokeMax := 1.0);
END_PROGRAM
