PROGRAM TC_FB_DL_RareEarthSxTrainSupervisorSeq
VAR
    u : FB_DL_RareEarthSxTrainSupervisorSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, nStageCount := 1, rTotalAqFlow := 1.0, rTotalOrgFlow := 1.0, rRatioSet := 1.0, rBarrenConcPv := 1.0, rBarrenConcSet := 1.0, rRampPctPerMin := 1.0, tClearTimeout := T#100ms);
END_PROGRAM
