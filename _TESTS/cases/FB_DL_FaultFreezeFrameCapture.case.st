PROGRAM TC_FB_DL_FaultFreezeFrameCapture
VAR
    u : FB_DL_FaultFreezeFrameCapture;
END_VAR
u(bEn := TRUE, bFault := TRUE, aValue := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], dwNowMs := 16#01, bClear := TRUE);
END_PROGRAM
