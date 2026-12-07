PROGRAM TC_FB_DL_SimLineStoppageInject
VAR
    u : FB_DL_SimLineStoppageInject;
END_VAR
u(bEnable := TRUE, rDtS := 1.0, rMtbfS := 1.0, rRepairS := 1.0, nReason := 1);
END_PROGRAM
