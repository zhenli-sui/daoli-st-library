PROGRAM TC_FB_DL_MethanolSynGasCompressSeq
VAR
    u : FB_DL_MethanolSynGasCompressSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rOilPress := 1.0, rOilPressMin := 1.0, rDischPress := 1.0, rDischPressSet := 1.0, rDischTemp := 1.0, rDischTempMax := 1.0, rVib := 1.0, rSpeedPct := 1.0, rRampPctPerMin := 1.0);
END_PROGRAM
