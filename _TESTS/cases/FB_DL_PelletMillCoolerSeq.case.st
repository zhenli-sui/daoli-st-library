PROGRAM TC_FB_DL_PelletMillCoolerSeq
VAR
    u : FB_DL_PelletMillCoolerSeq;
END_VAR
u(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rInTemp := 1.0, rOutTemp := 1.0, rAmbTemp := 1.0, rOutTempBand := 1.0, rLevel := 1.0, rMoisture := 1.0, bFanFb := TRUE, rStopTime := 1.0);
END_PROGRAM
