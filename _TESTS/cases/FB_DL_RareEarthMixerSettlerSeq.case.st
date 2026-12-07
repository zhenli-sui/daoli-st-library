PROGRAM TC_FB_DL_RareEarthMixerSettlerSeq
VAR
    u : FB_DL_RareEarthMixerSettlerSeq;
END_VAR
u(bEnable := TRUE, bReset := TRUE, rSetMixSpeed := 1.0, tMixTime := T#100ms, tSettleTime := T#100ms, rInterfaceLevel := 1.0, rInterfaceHiLimit := 1.0, rInterfaceLoLimit := 1.0, rAqValveFb := TRUE, rOrgValveFb := TRUE);
END_PROGRAM
