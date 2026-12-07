PROGRAM TC_FB_DL_SimFopdtPlant
VAR
    u : FB_DL_SimFopdtPlant;
END_VAR
u(rU := 1.0, rDt := 1.0, rGain := 1.0, rTau := 1.0, rDeadTime := 1.0, nDelayMax := 1, rY0 := 1.0, bEnable := TRUE, bReset := TRUE);
END_PROGRAM
