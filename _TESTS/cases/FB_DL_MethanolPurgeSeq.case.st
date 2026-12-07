PROGRAM TC_FB_DL_MethanolPurgeSeq
VAR
    u : FB_DL_MethanolPurgeSeq;
END_VAR
u(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rInertPct := 1.0, rInertSet := 1.0, rH2Purity := 1.0, rH2PurityMin := 1.0, rPurgeFlow := 1.0, bPurgeValveFb := TRUE, rPurgeStepPct := 1.0);
END_PROGRAM
