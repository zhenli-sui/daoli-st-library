PROGRAM TC_FB_DL_DiagBumplessFailoverSwitch
VAR
    u : FB_DL_DiagBumplessFailoverSwitch;
END_VAR
u(rPrimary := 1.0, rSecondary := 1.0, bPrimaryFault := TRUE, bSecondaryFault := TRUE, rMaxRate := 1.0, rTrackBand := 1.0, tScanS := 1.0, tStable := T#100ms);
END_PROGRAM
