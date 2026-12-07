PROGRAM TC_FB_DL_PelletMillConditionerSeq
VAR
    u : FB_DL_PelletMillConditionerSeq;
END_VAR
u(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rFeedRate := 1.0, rSteamPress := 1.0, rSteamPressMin := 1.0, rOutTemp := 1.0, rTempSet := 1.0, rMoisture := 1.0, rMoistureSet := 1.0, rMoistureMax := 1.0, rSteamValveFb := 1.0);
END_PROGRAM
