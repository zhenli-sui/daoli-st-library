PROGRAM TC_FB_DL_AirveyorLinePurgeSeq
VAR
    u : FB_DL_AirveyorLinePurgeSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rLineDp := 1.0, rLineDpMax := 1.0, rAirFlow := 1.0, rAirFlowRated := 1.0, rPurgePress := 1.0, tPulse := T#100ms, nMaxRetry := 1);
END_PROGRAM
