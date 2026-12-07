PROGRAM TC_FB_DL_PelletMillMainDriveSeq
VAR
    u : FB_DL_PelletMillMainDriveSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rCurrent := 1.0, rCurrentRated := 1.0, rWindingTemp := 1.0, rWindingTempMax := 1.0, rOilPress := 1.0, rOilPressMin := 1.0, nStartRetryMax := 1, tLoadTimeout := T#100ms);
END_PROGRAM
