PROGRAM TC_FC_DL_BacnetServiceFrameChoice
VAR
    byChoice : BYTE;
    bConfirmed : BOOL;
    nServiceId_o : INT;
    nClass_o : INT;
    bKnown_o : BOOL;
    bAlarmLike_o : BOOL;
END_VAR
FC_DL_BacnetServiceFrameChoice(byChoice := 8, bConfirmed := FALSE, nServiceId => nServiceId_o, nClass => nClass_o, bKnown => bKnown_o, bAlarmLike => bAlarmLike_o);
END_PROGRAM
