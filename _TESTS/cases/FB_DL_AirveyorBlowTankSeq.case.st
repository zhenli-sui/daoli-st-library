PROGRAM TC_FB_DL_AirveyorBlowTankSeq
VAR
    u : FB_DL_AirveyorBlowTankSeq;
END_VAR
u(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rTankPress := 1.0, rPressSet := 1.0, rPressMax := 1.0, rTankLevel := 1.0, bInletFb := TRUE, bOutletFb := TRUE, tInletMax := T#100ms, tPurge := T#100ms);
END_PROGRAM
