PROGRAM TC_FC_DL_AsrsShuttleTierHandoff
VAR
    bVehOnDeck : BOOL;
    bAlignDone : BOOL;
    bHeartOk : BOOL;
    bDeckFree : BOOL;
    bLevelLocked : BOOL;
    bTargetValid : BOOL;
    nHandoffStep_o : INT;
    nBlockReason_o : INT;
END_VAR
FC_DL_AsrsShuttleTierHandoff(bVehOnDeck := TRUE, bAlignDone := TRUE, bHeartOk := TRUE, bDeckFree := TRUE, bLevelLocked := FALSE, bTargetValid := TRUE, nHandoffStep => nHandoffStep_o, nBlockReason => nBlockReason_o);
END_PROGRAM
