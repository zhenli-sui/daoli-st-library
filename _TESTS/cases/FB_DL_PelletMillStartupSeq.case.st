PROGRAM TC_FB_DL_PelletMillStartupSeq
VAR
    u : FB_DL_PelletMillStartupSeq;
END_VAR
u(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, bDustFanFb := TRUE, bConveyFb := TRUE, bCoolerFb := TRUE, rMainCurrent := 1.0, rMainCurrentRated := 1.0, rCondTemp := 1.0, rSteamPress := 1.0, bCutterFb := TRUE, rFeederHz := 1.0, bSafetyDoorClosed := TRUE, tPhaseTimeout := T#100ms);
END_PROGRAM
